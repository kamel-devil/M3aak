import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/services/local_dose_reminder_service.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/push_notification/models/notification_body.dart';
import 'package:kk_thotix_m3aak/push_notification/notification_helper.dart';

void main() {
  group('ConfigModel.patientHealthProfileStatus', () {
    test('parses integer 1 and 0 correctly', () {
      final ConfigModel enabled = ConfigModel.fromJson(<String, dynamic>{
        'patient_health_profile_status': 1,
      });
      final ConfigModel disabled = ConfigModel.fromJson(<String, dynamic>{
        'patient_health_profile_status': 0,
      });

      expect(enabled.patientHealthProfileStatus, 1);
      expect(disabled.patientHealthProfileStatus, 0);
    });

    test('parses boolean true/false and string values safely', () {
      final ConfigModel fromTrue = ConfigModel.fromJson(<String, dynamic>{
        'patient_health_profile_status': true,
      });
      final ConfigModel fromFalse = ConfigModel.fromJson(<String, dynamic>{
        'patient_health_profile_status': false,
      });
      final ConfigModel fromString = ConfigModel.fromJson(<String, dynamic>{
        'patient_health_profile_status': '1',
      });
      final ConfigModel fromMissing = ConfigModel.fromJson(<String, dynamic>{});

      expect(fromTrue.patientHealthProfileStatus, 1);
      expect(fromFalse.patientHealthProfileStatus, 0);
      expect(fromString.patientHealthProfileStatus, 1);
      expect(fromMissing.patientHealthProfileStatus, 0);
    });
  });

  group('ConfigModel.patientChronicAlertsStatus', () {
    test('parses integer, boolean, string, and missing values safely', () {
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': 1,
        }).patientChronicAlertsStatus,
        1,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': 0,
        }).patientChronicAlertsStatus,
        0,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': true,
        }).patientChronicAlertsStatus,
        1,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': false,
        }).patientChronicAlertsStatus,
        0,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': '1',
        }).patientChronicAlertsStatus,
        1,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{
          'patient_chronic_alerts_status': 'true',
        }).patientChronicAlertsStatus,
        1,
      );
      expect(
        ConfigModel.fromJson(<String, dynamic>{}).patientChronicAlertsStatus,
        0,
      );
    });
  });

  group('PatientProfileDetailModel parsing', () {
    test('parses complete profile detail payload with nested collections', () {
      final Map<String, dynamic> payload = <String, dynamic>{
        'profile': <String, dynamic>{
          'id': 1,
          'user_id': 5,
          'full_name': 'Ahmed Hassan',
          'relation': 'self',
          'is_primary': true,
          'gender': 'male',
          'date_of_birth': '1992-05-10',
          'age_years': 34,
          'blood_type': 'O+',
          'weight_kg': 78.5,
          'height_cm': 175,
          'is_pregnant': false,
          'is_breastfeeding': false,
          'chronic_conditions': <String>['Hypertension'],
          'drug_allergies': <String>['Penicillin', 'Sulfa'],
          'food_allergies': <String>[],
          'emergency_contact_name': 'Sara Hassan',
          'emergency_contact_phone': '+201001234567',
          'medical_notes': 'Monitor BP weekly',
          'share_with_pharmacist': false,
          'consent_accepted_at': '2026-12-01T10:00:00Z',
          'has_critical_alerts': true,
          'active_medications_count': 1,
          'documents_count': 1,
        },
        'active_medications': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 101,
            'patient_profile_id': 1,
            'product_id': 55,
            'product_slug': 'concor-5mg-30-tabs',
            'can_reorder': true,
            'order_id': 9001,
            'prescription_id': null,
            'source': 'order_auto',
            'medicine_name': 'Concor 5mg',
            'active_ingredient': 'Bisoprolol',
            'dosage': '1 tablet',
            'frequency': 'Once daily',
            'quantity': '1 box',
            'pharmacy_name': 'M3aak Central Pharmacy',
            'is_chronic': true,
            'refill_interval_days': 30,
            'next_refill_date': '2027-01-10',
            'refill_reminder_enabled': true,
            'remind_before_days': 5,
            'reminder_preferred_hour': 18,
            'snoozed_until': '2026-12-30',
            'last_refilled_at': '2026-12-10T08:00:00Z',
            'dose_reminder_enabled': true,
            'dose_times': <String>['08:00', '20:00'],
            'days_until_refill': -2,
            'refill_urgency': 'overdue',
            'status': 'active',
            'started_at': '2026-01-10',
            'ended_at': null,
            'dispensed_at': '2026-12-10',
            'pharmacist_note': 'Take in the morning before breakfast.',
            'patient_note': 'No side effects',
            'hidden_by_patient': false,
            'created_at': '2026-12-10T08:00:00Z',
          },
        ],
        'past_medications': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 102,
            'patient_profile_id': 1,
            'source': 'manual',
            'medicine_name': 'Augmentin 1g',
            'status': 'completed',
            'is_chronic': false,
            'can_reorder': false,
          },
        ],
        'prescriptions': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 10,
            'status': 'reviewed',
            'notes': 'Monthly refill',
            'admin_note': 'Ready for pickup',
            'created_at': '2026-12-05T12:00:00Z',
            'images': <Map<String, dynamic>>[
              <String, dynamic>{
                'url': 'https://ma3ak.thotix.net/storage/rx/10.jpg',
                'status': 200,
              },
            ],
          },
        ],
        'documents': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 2,
            'patient_profile_id': 1,
            'document_type': 'lab_result',
            'title': 'CBC Blood Test',
            'doctor_name': 'Dr. Mona',
            'facility_name': 'Al Mokhtabar',
            'document_date': '2026-12-01',
            'notes': 'All values within normal range',
            'files': <Map<String, dynamic>>[
              <String, dynamic>{
                'file_name': 'cbc.pdf',
                'extension': 'pdf',
                'is_pdf': true,
                'url': 'https://ma3ak.thotix.net/storage/docs/cbc.pdf',
                'status': 200,
              },
            ],
            'created_at': '2026-12-01T09:00:00Z',
          },
        ],
        'active_shares': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 4,
            'patient_profile_id': 1,
            'short_code': 'M3-AB12CD',
            'label': 'Dr. Ahmed',
            'requires_pin': true,
            'scope': <String, dynamic>{
              'vitals': true,
              'allergies': true,
              'medications': true,
              'prescriptions': true,
              'documents': false,
            },
            'expires_at': '2026-12-27T10:00:00Z',
            'max_views': 20,
            'views_count': 1,
            'is_active': true,
            'last_accessed_at': '2026-12-26T09:30:00Z',
            'created_at': '2026-12-26T09:00:00Z',
          },
        ],
        'recent_access_logs': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 9,
            'actor_type': 'doctor_share_link',
            'actor_label': 'Dr. Ahmed',
            'viewed_sections': <String>['vitals', 'allergies', 'medications'],
            'accessed_at': '2026-12-26T09:30:00Z',
          },
        ],
        'alerts_summary': <String, dynamic>{
          'enabled': true,
          'counts': <String, dynamic>{
            'total': 2,
            'overdue': 1,
            'due_today': 1,
            'upcoming': 0,
          },
          'alerts': <Map<String, dynamic>>[
            <String, dynamic>{
              'alert_id': 12,
              'patient_profile_id': 1,
              'profile_name': 'Ahmed Hassan',
              'profile_relation': 'self',
              'medication_id': 101,
              'medicine_name': 'Concor 5mg',
              'dosage': '5mg',
              'frequency': 'Once daily',
              'product_id': 55,
              'product_slug': 'concor-5mg-30-tabs',
              'can_reorder': true,
              'refill_interval_days': 30,
              'next_refill_date': '2026-12-25',
              'days_until_refill': -2,
              'urgency': 'overdue',
              'snoozed_until': null,
              'dose_reminder_enabled': true,
              'dose_times': <String>['08:00', '20:00'],
            },
            <String, dynamic>{
              'alert_id': 13,
              'patient_profile_id': 2,
              'profile_name': 'Fatma Hassan',
              'profile_relation': 'mother',
              'medication_id': 205,
              'medicine_name': 'Glucophage 1000mg',
              'dosage': '1000mg',
              'frequency': 'Twice daily',
              'product_id': null,
              'product_slug': null,
              'can_reorder': false,
              'refill_interval_days': 30,
              'next_refill_date': '2026-12-27',
              'days_until_refill': 0,
              'urgency': 'due_today',
              'snoozed_until': null,
              'dose_reminder_enabled': false,
              'dose_times': <String>[],
            },
          ],
        },
      };

      final PatientProfileDetailModel detail =
          PatientProfileDetailModel.fromJson(payload);

      expect(detail.profile.id, 1);
      expect(detail.profile.fullName, 'Ahmed Hassan');
      expect(detail.profile.bloodType, 'O+');
      expect(detail.profile.weightKg, 78.5);
      expect(detail.profile.heightCm, 175.0);
      expect(detail.profile.drugAllergies, <String>['Penicillin', 'Sulfa']);
      expect(detail.profile.chronicConditions, <String>['Hypertension']);
      expect(detail.profile.shareWithPharmacist, isFalse);
      expect(detail.profile.hasCriticalAlerts, isTrue);

      expect(detail.activeMedications, hasLength(1));
      final PatientMedicationModel med = detail.activeMedications.first;
      expect(med.id, 101);
      expect(med.productId, 55);
      expect(med.productSlug, 'concor-5mg-30-tabs');
      expect(med.canReorder, isTrue);
      expect(med.source, 'order_auto');
      expect(med.isChronic, isTrue);
      expect(med.refillIntervalDays, 30);
      expect(med.refillReminderEnabled, isTrue);
      expect(med.remindBeforeDays, 5);
      expect(med.reminderPreferredHour, 18);
      expect(med.snoozedUntil, '2026-12-30');
      expect(med.lastRefilledAt, '2026-12-10T08:00:00Z');
      expect(med.doseReminderEnabled, isTrue);
      expect(med.doseTimes, <String>['08:00', '20:00']);
      expect(med.daysUntilRefill, -2);
      expect(med.refillUrgency, 'overdue');
      expect(med.pharmacistNote, 'Take in the morning before breakfast.');

      expect(detail.pastMedications, hasLength(1));
      expect(detail.pastMedications.first.status, 'completed');
      expect(detail.pastMedications.first.refillReminderEnabled, isFalse);
      expect(detail.pastMedications.first.remindBeforeDays, 3);
      expect(detail.pastMedications.first.reminderPreferredHour, 10);
      expect(detail.pastMedications.first.doseReminderEnabled, isFalse);
      expect(detail.pastMedications.first.doseTimes, isEmpty);
      expect(detail.pastMedications.first.refillUrgency, 'none');

      expect(detail.alertsSummary, isNotNull);
      expect(detail.alertsSummary!.enabled, isTrue);
      expect(detail.alertsSummary!.dueCount, 2);
      expect(detail.alertsSummary!.hasAlerts, isTrue);
      expect(detail.alertsSummary!.counts.total, 2);
      expect(detail.alertsSummary!.counts.overdue, 1);
      expect(detail.alertsSummary!.counts.dueToday, 1);
      expect(detail.alertsSummary!.counts.upcoming, 0);
      expect(detail.alertsSummary!.alerts, hasLength(2));
      expect(detail.alertsSummary!.alerts.first.alertId, 12);
      expect(detail.alertsSummary!.alerts.first.urgency, 'overdue');
      expect(detail.alertsSummary!.alerts.first.canReorder, isTrue);
      expect(detail.alertsSummary!.alerts.first.doseTimes, <String>['08:00', '20:00']);
      expect(detail.alertsSummary!.alerts.last.patientProfileId, 2);
      expect(detail.alertsSummary!.alerts.last.canReorder, isFalse);
      expect(detail.alertsSummary!.alerts.last.daysUntilRefill, 0);

      expect(detail.prescriptions, hasLength(1));
      expect(detail.prescriptions.first.imageUrls, <String>[
        'https://ma3ak.thotix.net/storage/rx/10.jpg',
      ]);

      expect(detail.documents, hasLength(1));
      expect(detail.documents.first.files.first.isPdf, isTrue);
      expect(detail.documents.first.files.first.fileName, 'cbc.pdf');

      expect(detail.activeShares, hasLength(1));
      expect(detail.activeShares.first.shortCode, 'M3-AB12CD');
      expect(detail.activeShares.first.requiresPin, isTrue);
      expect(detail.activeShares.first.scope['documents'], isFalse);

      expect(detail.recentAccessLogs, hasLength(1));
      expect(detail.recentAccessLogs.first.viewedSections, <String>[
        'vitals',
        'allergies',
        'medications',
      ]);
    });
  });

  group('CreatedSharePassModel parsing', () {
    test('parses QR SVG, short code, PIN, share URL, and scope', () {
      final CreatedSharePassModel pass = CreatedSharePassModel.fromJson(
        <String, dynamic>{
          'message': 'Share link created',
          'token_id': 42,
          'share_url': 'https://ma3ak.thotix.net/p/M3-ZX99YY',
          'short_code': 'M3-ZX99YY',
          'pin': '4821',
          'qr_svg': '<svg viewBox="0 0 100 100"></svg>',
          'expires_at': '2026-12-27T12:00:00Z',
          'scope': <String, dynamic>{
            'vitals': true,
            'allergies': 1,
            'medications': true,
            'prescriptions': false,
            'documents': 0,
          },
        },
      );

      expect(pass.tokenId, 42);
      expect(pass.shareUrl, 'https://ma3ak.thotix.net/p/M3-ZX99YY');
      expect(pass.shortCode, 'M3-ZX99YY');
      expect(pass.pin, '4821');
      expect(pass.qrSvg, contains('<svg'));
      expect(pass.scope['vitals'], isTrue);
      expect(pass.scope['allergies'], isTrue);
      expect(pass.scope['prescriptions'], isFalse);
      expect(pass.scope['documents'], isFalse);
    });
  });

  group('ChronicAlertsSummaryModel & LocalDoseReminderService', () {
    test('returns zero dueCount when feature is disabled', () {
      final ChronicAlertsSummaryModel disabled =
          ChronicAlertsSummaryModel.fromJson(<String, dynamic>{
        'enabled': false,
        'counts': <String, dynamic>{
          'total': 3,
          'overdue': 2,
          'due_today': 1,
          'upcoming': 0,
        },
        'alerts': <Map<String, dynamic>>[
          <String, dynamic>{
            'alert_id': 1,
            'patient_profile_id': 1,
            'profile_name': 'Self',
            'medication_id': 10,
            'medicine_name': 'Concor',
            'urgency': 'overdue',
          },
        ],
      });

      expect(disabled.enabled, isFalse);
      expect(disabled.hasAlerts, isFalse);
      expect(disabled.dueCount, 0);
    });

    test('computes deterministic dose reminder notification IDs in reserved range', () {
      final int id0 = LocalDoseReminderService.notificationIdFor(5, 0);
      final int id1 = LocalDoseReminderService.notificationIdFor(5, 1);
      final int id3 = LocalDoseReminderService.notificationIdFor(5, 3);

      expect(id0, 410020);
      expect(id1, 410021);
      expect(id3, 410023);
      expect(LocalDoseReminderService.isDoseReminderId(id0), isTrue);
      expect(LocalDoseReminderService.isDoseReminderId(0), isFalse);
      expect(LocalDoseReminderService.isDoseReminderId(409999), isFalse);
    });

    test('parses valid and rejects invalid HH:MM dose times', () {
      expect(LocalDoseReminderService.parseDoseTime('08:30'), (hour: 8, minute: 30));
      expect(LocalDoseReminderService.parseDoseTime('23:59'), (hour: 23, minute: 59));
      expect(LocalDoseReminderService.parseDoseTime('00:00'), (hour: 0, minute: 0));
      expect(LocalDoseReminderService.parseDoseTime('24:00'), isNull);
      expect(LocalDoseReminderService.parseDoseTime('12:60'), isNull);
      expect(LocalDoseReminderService.parseDoseTime('invalid'), isNull);
    });

    test('converts chronic_refill_reminder FCM payload without falling back to chatting', () {
      final NotificationBody body = NotificationHelper.convertNotification(
        <String, dynamic>{
          'type': 'chronic_refill_reminder',
          'title': 'Medication Refill Due',
          'product_id': '44',
          'slug': 'concor-5mg',
        },
      );

      expect(body.type, 'chronic_refill_reminder');
      expect(body.title, 'Medication Refill Due');
      expect(body.productId, '44');
      expect(body.slug, 'concor-5mg');
    });
  });
}
