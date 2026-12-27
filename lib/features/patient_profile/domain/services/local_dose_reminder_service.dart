import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/main.dart';
// ignore: depend_on_referenced_packages
import 'package:timezone/data/latest_all.dart' as tz_data;
// ignore: depend_on_referenced_packages
import 'package:timezone/timezone.dart' as tz;

/// Offline, device-local daily medication dose alarm scheduler.
///
/// Uses a dedicated Android channel (`m3aak_dose_reminders`) and deterministic
/// notification IDs in `[410000, 445999]` so dose alarms never collide with
/// order/chat/FCM notifications and can be cleanly updated or wiped on logout.
class LocalDoseReminderService {
  LocalDoseReminderService._();

  static const String channelId = 'm3aak_dose_reminders';
  static const String channelName = 'Medication Dose Reminders';
  static const String channelDescription =
      'Daily offline reminders for your personal medication schedule.';

  static const int minNotificationId = 410000;
  static const int maxSlotsPerMedication = 4;
  static const int _medModulus = 9000;
  static const int maxNotificationId =
      minNotificationId + (_medModulus * maxSlotsPerMedication) - 1;

  static bool _tzInitialized = false;

  static bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  /// Deterministic notification ID for a medication slot (`slotIndex` in `0..3`).
  static int notificationIdFor(int medicationId, int slotIndex) {
    final int safeMedId = medicationId < 0 ? medicationId.abs() : medicationId;
    final int safeSlot = slotIndex.clamp(0, maxSlotsPerMedication - 1);
    return minNotificationId + ((safeMedId % _medModulus) * maxSlotsPerMedication) + safeSlot;
  }

  /// Whether [id] belongs to this service's reserved dose-reminder range.
  static bool isDoseReminderId(int id) =>
      id >= minNotificationId && id <= maxNotificationId;

  /// Parses an `"HH:MM"` string (24h) into `(hour, minute)` or `null` if invalid.
  static ({int hour, int minute})? parseDoseTime(String raw) {
    final String trimmed = raw.trim();
    final List<String> parts = trimmed.split(':');
    if (parts.length != 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return (hour: hour, minute: minute);
  }

  static void _ensureTimeZoneInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(_resolveDeviceLocalLocation());
    _tzInitialized = true;
  }

  static tz.Location _resolveDeviceLocalLocation() {
    final DateTime now = DateTime.now();
    final int offsetMs = now.timeZoneOffset.inMilliseconds;
    final String tzName = now.timeZoneName.trim();
    final Map<String, tz.Location> locations = tz.timeZoneDatabase.locations;

    final tz.Location? direct = locations[tzName];
    if (direct != null && direct.currentTimeZone.offset == offsetMs) {
      return direct;
    }

    const List<String> preferredZones = <String>[
      'Africa/Cairo',
      'Asia/Riyadh',
      'Asia/Dubai',
      'Asia/Kuwait',
      'Asia/Qatar',
      'Asia/Amman',
      'Asia/Beirut',
      'Africa/Casablanca',
      'Africa/Tunis',
      'Europe/London',
      'Europe/Paris',
      'America/New_York',
      'UTC',
    ];
    for (final String name in preferredZones) {
      final tz.Location? candidate = locations[name];
      if (candidate != null && candidate.currentTimeZone.offset == offsetMs) {
        return candidate;
      }
    }

    tz.Location? offsetOnlyMatch;
    for (final tz.Location loc in locations.values) {
      final tz.TimeZone current = loc.currentTimeZone;
      if (current.offset == offsetMs) {
        if (current.abbreviation == tzName && !loc.name.startsWith('Etc/')) {
          return loc;
        }
        if (offsetOnlyMatch == null && !loc.name.startsWith('Etc/')) {
          offsetOnlyMatch = loc;
        }
      }
    }

    return offsetOnlyMatch ?? tz.UTC;
  }

  static NotificationDetails _buildNotificationDetails() {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      icon: 'notification_icon',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.private,
    );
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  static String _buildPayload({
    required int profileId,
    required int medicationId,
    required int slotIndex,
  }) {
    return jsonEncode(<String, dynamic>{
      'type': 'chronic_refill_reminder',
      'source': 'local_dose_reminder',
      'profile_id': profileId,
      'medication_id': medicationId,
      'slot_index': slotIndex,
    });
  }

  static int? _extractProfileIdFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(payload);
      if (decoded is Map && decoded['profile_id'] != null) {
        final dynamic raw = decoded['profile_id'];
        if (raw is int) return raw;
        return int.tryParse(raw.toString());
      }
    } catch (_) {}
    return null;
  }

  /// Syncs offline daily dose reminders for a single family profile without
  /// disturbing scheduled alarms belonging to other family profiles.
  static Future<void> syncMedicationsForProfile({
    required int profileId,
    required String profileName,
    required List<PatientMedicationModel> activeMedications,
    List<PatientMedicationModel> pastMedications =
        const <PatientMedicationModel>[],
    bool isArabic = false,
  }) async {
    if (!_isSupportedPlatform) return;

    try {
      _ensureTimeZoneInitialized();

      // 1. Cancel any previously scheduled dose alarms owned by this profile.
      await cancelDoseRemindersForProfile(profileId);

      // 2. Also ensure past/disabled medications in this payload have no lingering slots.
      for (final PatientMedicationModel med in <PatientMedicationModel>[
        ...activeMedications,
        ...pastMedications,
      ]) {
        if (med.id <= 0) continue;
        final bool shouldSchedule = med.status == 'active' &&
            med.doseReminderEnabled &&
            med.doseTimes.isNotEmpty;
        if (!shouldSchedule) {
          await cancelDoseRemindersForMedication(med.id);
        }
      }

      // 3. Schedule all enabled active medication dose slots (up to 4/day).
      final NotificationDetails details = _buildNotificationDetails();
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

      for (final PatientMedicationModel med in activeMedications) {
        if (med.id <= 0 ||
            med.status != 'active' ||
            !med.doseReminderEnabled ||
            med.doseTimes.isEmpty) {
          continue;
        }

        final List<String> slots =
            med.doseTimes.take(maxSlotsPerMedication).toList();
        for (int slotIndex = 0; slotIndex < slots.length; slotIndex++) {
          final ({int hour, int minute})? parsed = parseDoseTime(slots[slotIndex]);
          if (parsed == null) continue;

          tz.TZDateTime scheduled = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day,
            parsed.hour,
            parsed.minute,
          );
          if (!scheduled.isAfter(now)) {
            scheduled = scheduled.add(const Duration(days: 1));
          }

          final String dosagePart =
              (med.dosage != null && med.dosage!.trim().isNotEmpty)
                  ? ' (${med.dosage!.trim()})'
                  : '';
          final String trimmedProfile = profileName.trim();
          final String profilePart =
              trimmedProfile.isNotEmpty ? ' • $trimmedProfile' : '';

          final String title =
              isArabic ? 'موعد جرعة الدواء 💊' : 'Medication Dose Reminder 💊';
          final String body = isArabic
              ? '${med.medicineName}$dosagePart$profilePart — تذكير شخصي بجرعتك اليومية'
              : '${med.medicineName}$dosagePart$profilePart — Personal daily dose reminder';

          await flutterLocalNotificationsPlugin.zonedSchedule(
            notificationIdFor(med.id, slotIndex),
            title,
            body,
            scheduled,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: _buildPayload(
              profileId: profileId,
              medicationId: med.id,
              slotIndex: slotIndex,
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('LocalDoseReminderService.syncMedicationsForProfile error: $e');
      }
    }
  }

  /// Cancels all 4 possible daily dose slots for a single medication.
  static Future<void> cancelDoseRemindersForMedication(int medicationId) async {
    if (!_isSupportedPlatform || medicationId <= 0) return;
    try {
      for (int slot = 0; slot < maxSlotsPerMedication; slot++) {
        await flutterLocalNotificationsPlugin.cancel(
          notificationIdFor(medicationId, slot),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'LocalDoseReminderService.cancelDoseRemindersForMedication error: $e',
        );
      }
    }
  }

  /// Cancels all scheduled dose reminders belonging to a specific family profile.
  static Future<void> cancelDoseRemindersForProfile(int profileId) async {
    if (!_isSupportedPlatform || profileId <= 0) return;
    try {
      final List<PendingNotificationRequest> pending =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      for (final PendingNotificationRequest req in pending) {
        if (!isDoseReminderId(req.id)) continue;
        final int? ownerProfileId = _extractProfileIdFromPayload(req.payload);
        if (ownerProfileId == profileId) {
          await flutterLocalNotificationsPlugin.cancel(req.id);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          'LocalDoseReminderService.cancelDoseRemindersForProfile error: $e',
        );
      }
    }
  }

  /// Cancels EVERY scheduled dose reminder across all profiles (e.g. on logout).
  static Future<void> cancelAllDoseReminders() async {
    if (!_isSupportedPlatform) return;
    try {
      final List<PendingNotificationRequest> pending =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      for (final PendingNotificationRequest req in pending) {
        if (isDoseReminderId(req.id)) {
          await flutterLocalNotificationsPlugin.cancel(req.id);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('LocalDoseReminderService.cancelAllDoseReminders error: $e');
      }
    }
  }
}
