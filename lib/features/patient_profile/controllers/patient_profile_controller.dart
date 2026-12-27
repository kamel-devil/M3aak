import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/services/local_dose_reminder_service.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/services/patient_profile_service_interface.dart';
import 'package:kk_thotix_m3aak/helper/api_checker.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PatientProfileController with ChangeNotifier {
  final PatientProfileServiceInterface patientProfileServiceInterface;

  PatientProfileController({required this.patientProfileServiceInterface});

  bool _isFeatureEnabled = true;
  bool get isFeatureEnabled => _isFeatureEnabled;

  List<PatientProfileModel> _profiles = <PatientProfileModel>[];
  List<PatientProfileModel> get profiles => _profiles;

  int? _activeProfileId;
  int? get activeProfileId => _activeProfileId;

  PatientProfileDetailModel? _currentDetail;
  PatientProfileDetailModel? get currentDetail => _currentDetail;

  ChronicAlertsSummaryModel? _alertsSummary;
  ChronicAlertsSummaryModel? get alertsSummary =>
      _alertsSummary ?? _currentDetail?.alertsSummary;

  int get dueAlertsCount => alertsSummary?.dueCount ?? 0;

  bool _isLoadingAlerts = false;
  bool get isLoadingAlerts => _isLoadingAlerts;

  final Set<int> _processingAlertMedicationIds = <int>{};
  bool isProcessingAlert(int medicationId) =>
      _processingAlertMedicationIds.contains(medicationId);

  PatientProfileModel? get activeProfile {
    if (_activeProfileId != null) {
      for (final PatientProfileModel item in _profiles) {
        if (item.id == _activeProfileId) return item;
      }
    }
    if (_currentDetail != null) return _currentDetail!.profile;
    return _profiles.isNotEmpty ? _profiles.first : null;
  }

  List<MedicineSuggestionModel> _medicineSuggestions =
      <MedicineSuggestionModel>[];
  List<MedicineSuggestionModel> get medicineSuggestions => _medicineSuggestions;

  bool _isLoadingProfiles = false;
  bool get isLoadingProfiles => _isLoadingProfiles;

  bool _isLoadingDetail = false;
  bool get isLoadingDetail => _isLoadingDetail;

  bool _isSavingProfile = false;
  bool get isSavingProfile => _isSavingProfile;

  bool _isDeletingProfile = false;
  bool get isDeletingProfile => _isDeletingProfile;

  bool _isSyncingOrders = false;
  bool get isSyncingOrders => _isSyncingOrders;

  bool _isSubmittingMedication = false;
  bool get isSubmittingMedication => _isSubmittingMedication;

  bool _isUploadingDocument = false;
  bool get isUploadingDocument => _isUploadingDocument;

  bool _isCreatingShare = false;
  bool get isCreatingShare => _isCreatingShare;

  bool _isRevokingShare = false;
  bool get isRevokingShare => _isRevokingShare;

  bool _isExportingPdf = false;
  bool get isExportingPdf => _isExportingPdf;

  bool _isSearchingMedicines = false;
  bool get isSearchingMedicines => _isSearchingMedicines;

  bool _isLoadingLogs = false;
  bool get isLoadingLogs => _isLoadingLogs;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _searchRequestSeq = 0;

  bool _isSuccess(ApiResponseModel res) {
    final int? code = res.response?.statusCode;
    return code != null && code >= 200 && code < 300;
  }

  void _showToast(String? message, {bool isError = false}) {
    final BuildContext? ctx = Get.context;
    if (ctx != null && message != null && message.trim().isNotEmpty) {
      showCustomSnackBar(message, ctx, isError: isError);
    }
  }

  void _showTranslatedToast(
    String key,
    String fallback, {
    bool isError = false,
  }) {
    final BuildContext? ctx = Get.context;
    if (ctx == null) return;
    final String msg = getTranslated(key, ctx) ?? fallback;
    showCustomSnackBar(msg, ctx, isError: isError);
  }

  String _extractServerMessage(ApiResponseModel res, String fallbackKey) {
    final dynamic data = res.response?.data;
    if (data is Map && data['message'] != null) {
      final String msg = data['message'].toString().trim();
      if (msg.isNotEmpty) return msg;
    }
    final BuildContext? ctx = Get.context;
    if (ctx != null) {
      return getTranslated(fallbackKey, ctx) ?? fallbackKey;
    }
    return fallbackKey;
  }

  bool _isArabicLocale() {
    try {
      final BuildContext? ctx = Get.context;
      if (ctx != null) {
        return Localizations.localeOf(ctx).languageCode == 'ar';
      }
    } catch (_) {}
    return false;
  }

  Future<void> _syncLocalDoseAlarmsForDetail(
    PatientProfileDetailModel detail,
  ) async {
    await LocalDoseReminderService.syncMedicationsForProfile(
      profileId: detail.profile.id,
      profileName: detail.profile.fullName,
      activeMedications: detail.activeMedications,
      pastMedications: detail.pastMedications,
      isArabic: _isArabicLocale(),
    );
  }

  void clear() {
    _isFeatureEnabled = true;
    _profiles = <PatientProfileModel>[];
    _activeProfileId = null;
    _currentDetail = null;
    _alertsSummary = null;
    _processingAlertMedicationIds.clear();
    _medicineSuggestions = <MedicineSuggestionModel>[];
    _errorMessage = null;
    unawaited(LocalDoseReminderService.cancelAllDoseReminders());
    unawaited(_purgeExportedTempPdfs());
    notifyListeners();
  }

  Future<void> _purgeExportedTempPdfs() async {
    if (kIsWeb) return;
    try {
      final Directory tempDir = await getTemporaryDirectory();
      await for (final FileSystemEntity entity in tempDir.list()) {
        if (entity is File &&
            p.basename(entity.path).startsWith('m3aak_health_file_') &&
            entity.path.endsWith('.pdf')) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> loadProfiles({int? selectProfileId}) async {
    _isLoadingProfiles = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.getProfiles();
      if (_isSuccess(res) && res.response?.data is Map) {
        final PatientProfileListResponseModel parsed =
            PatientProfileListResponseModel.fromJson(
          Map<String, dynamic>.from(res.response!.data as Map),
        );
        _isFeatureEnabled = parsed.enabled;
        _profiles = parsed.profiles;

        if (!_isFeatureEnabled || _profiles.isEmpty) {
          _activeProfileId = null;
          _currentDetail = null;
          _alertsSummary = null;
          _isLoadingProfiles = false;
          unawaited(LocalDoseReminderService.cancelAllDoseReminders());
          notifyListeners();
          return;
        }

        final int targetId;
        if (selectProfileId != null &&
            _profiles.any((p) => p.id == selectProfileId)) {
          targetId = selectProfileId;
        } else if (_activeProfileId != null &&
            _profiles.any((p) => p.id == _activeProfileId)) {
          targetId = _activeProfileId!;
        } else if (parsed.activeProfileId != null &&
            _profiles.any((p) => p.id == parsed.activeProfileId)) {
          targetId = parsed.activeProfileId!;
        } else {
          targetId = _profiles.first.id;
        }

        _activeProfileId = targetId;
        _isLoadingProfiles = false;
        notifyListeners();
        await loadProfileDetail(targetId);
      } else {
        _errorMessage = res.error?.toString();
        ApiChecker.checkApi(res);
        _isLoadingProfiles = false;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString();
      _isLoadingProfiles = false;
      notifyListeners();
    }
  }

  Future<void> selectProfile(int profileId) async {
    if (_activeProfileId == profileId && _currentDetail?.profile.id == profileId) {
      return;
    }
    _activeProfileId = profileId;
    notifyListeners();
    await loadProfileDetail(profileId);
  }

  Future<void> refreshCurrentDetail() async {
    final int? id = _activeProfileId;
    if (id == null) {
      await loadProfiles();
      return;
    }
    await loadProfileDetail(id, silent: true);
  }

  Future<void> loadProfileDetail(int profileId, {bool silent = false}) async {
    if (!silent) {
      _isLoadingDetail = true;
      notifyListeners();
    }
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.getProfileDetail(profileId);
      if (_isSuccess(res) && res.response?.data is Map) {
        final PatientProfileDetailModel detail =
            PatientProfileDetailModel.fromJson(
          Map<String, dynamic>.from(res.response!.data as Map),
        );
        if (_activeProfileId == profileId || _activeProfileId == null) {
          _activeProfileId = detail.profile.id;
          _currentDetail = detail;
        }
        if (detail.alertsSummary != null) {
          _alertsSummary = detail.alertsSummary;
        }
        final int idx = _profiles.indexWhere((p) => p.id == detail.profile.id);
        if (idx >= 0) {
          _profiles[idx] = detail.profile;
        }
        unawaited(_syncLocalDoseAlarmsForDetail(detail));
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<bool> createProfile(Map<String, dynamic> body) async {
    if (_isSavingProfile) return false;
    _isSavingProfile = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.createProfile(body);
      if (_isSuccess(res) && res.response?.data is Map) {
        final Map<String, dynamic> map =
            Map<String, dynamic>.from(res.response!.data as Map);
        final PatientProfileModel? created = map['profile'] is Map
            ? PatientProfileModel.fromJson(
                Map<String, dynamic>.from(map['profile'] as Map),
              )
            : null;
        if (created != null && created.id > 0) {
          _profiles = <PatientProfileModel>[..._profiles, created];
          _activeProfileId = created.id;
          ok = true;
          _showToast(_extractServerMessage(res, 'patient_profile_created'));
          await loadProfileDetail(created.id);
        } else {
          ok = true;
          _showToast(_extractServerMessage(res, 'patient_profile_created'));
          await loadProfiles();
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> updateProfile(
    int profileId,
    Map<String, dynamic> body, {
    bool silentToast = false,
  }) async {
    if (_isSavingProfile) return false;
    _isSavingProfile = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.updateProfile(profileId, body);
      if (_isSuccess(res) && res.response?.data is Map) {
        final Map<String, dynamic> map =
            Map<String, dynamic>.from(res.response!.data as Map);
        if (map['profile'] is Map) {
          final PatientProfileModel updated = PatientProfileModel.fromJson(
            Map<String, dynamic>.from(map['profile'] as Map),
          );
          final int idx = _profiles.indexWhere((p) => p.id == updated.id);
          if (idx >= 0) {
            _profiles[idx] = updated;
          }
          if (_currentDetail?.profile.id == updated.id) {
            _currentDetail = _currentDetail!.copyWith(profile: updated);
          }
        }
        ok = true;
        if (!silentToast) {
          _showToast(_extractServerMessage(res, 'patient_profile_updated'));
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> toggleShareWithPharmacist(
    PatientProfileModel profile,
    bool value,
  ) async {
    final Map<String, dynamic> payload =
        profile.copyWith(shareWithPharmacist: value).toPayload();
    return updateProfile(profile.id, payload);
  }

  Future<bool> deleteProfile(int profileId) async {
    if (_isDeletingProfile) return false;
    _isDeletingProfile = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.deleteProfile(profileId);
      if (_isSuccess(res)) {
        _profiles.removeWhere((p) => p.id == profileId);
        if (_activeProfileId == profileId) {
          _currentDetail = null;
          _activeProfileId = _profiles.isNotEmpty ? _profiles.first.id : null;
        }
        ok = true;
        unawaited(LocalDoseReminderService.cancelDoseRemindersForProfile(profileId));
        _showToast(_extractServerMessage(res, 'patient_profile_deleted'));
        if (_activeProfileId != null) {
          await loadProfileDetail(_activeProfileId!);
        } else {
          _alertsSummary = null;
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isDeletingProfile = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> syncPastOrders() async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isSyncingOrders) return false;
    _isSyncingOrders = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.syncOrders(profileId);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'orders_synced_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSyncingOrders = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> searchMedicines(String query) async {
    final String trimmed = query.trim();
    final int reqId = ++_searchRequestSeq;
    if (trimmed.length < 2) {
      _medicineSuggestions = <MedicineSuggestionModel>[];
      _isSearchingMedicines = false;
      notifyListeners();
      return;
    }

    _isSearchingMedicines = true;
    notifyListeners();

    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.searchMedicines(trimmed);
      if (reqId != _searchRequestSeq) return;
      if (_isSuccess(res) && res.response?.data is Map) {
        final dynamic raw = (res.response!.data as Map)['medicines'];
        final List<MedicineSuggestionModel> parsed =
            <MedicineSuggestionModel>[];
        if (raw is List) {
          for (final dynamic item in raw) {
            if (item is Map) {
              parsed.add(
                MedicineSuggestionModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              );
            }
          }
        }
        _medicineSuggestions = parsed;
      } else {
        _medicineSuggestions = <MedicineSuggestionModel>[];
      }
    } catch (_) {
      if (reqId == _searchRequestSeq) {
        _medicineSuggestions = <MedicineSuggestionModel>[];
      }
    } finally {
      if (reqId == _searchRequestSeq) {
        _isSearchingMedicines = false;
        notifyListeners();
      }
    }
  }

  void clearMedicineSuggestions() {
    _searchRequestSeq++;
    _medicineSuggestions = <MedicineSuggestionModel>[];
    _isSearchingMedicines = false;
    notifyListeners();
  }

  Future<bool> addMedication(Map<String, dynamic> body) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isSubmittingMedication) return false;
    _isSubmittingMedication = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.addMedication(profileId, body);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'medication_added_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSubmittingMedication = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> updateMedication(
    int medicationId,
    Map<String, dynamic> body,
  ) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isSubmittingMedication) return false;
    _isSubmittingMedication = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .updateMedication(profileId, medicationId, body);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'medication_updated_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSubmittingMedication = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> deleteMedication(int medicationId) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isSubmittingMedication) return false;
    _isSubmittingMedication = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .deleteMedication(profileId, medicationId);
      if (_isSuccess(res)) {
        ok = true;
        unawaited(
          LocalDoseReminderService.cancelDoseRemindersForMedication(
            medicationId,
          ),
        );
        _showToast(_extractServerMessage(res, 'medication_deleted_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isSubmittingMedication = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> uploadDocument({
    required String title,
    required String documentType,
    String? doctorName,
    String? facilityName,
    String? documentDate,
    String? notes,
    required List<PatientUploadFile> files,
  }) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isUploadingDocument) return false;
    _isUploadingDocument = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.uploadDocument(
        profileId: profileId,
        title: title,
        documentType: documentType,
        doctorName: doctorName,
        facilityName: facilityName,
        documentDate: documentDate,
        notes: notes,
        files: files,
      );
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'document_uploaded_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isUploadingDocument = false;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> deleteDocument(int documentId) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isUploadingDocument) return false;
    _isUploadingDocument = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .deleteDocument(profileId, documentId);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'document_deleted_success'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isUploadingDocument = false;
      notifyListeners();
    }
    return ok;
  }

  Future<CreatedSharePassModel?> createSharePass(
    Map<String, dynamic> body,
  ) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isCreatingShare) return null;
    _isCreatingShare = true;
    notifyListeners();

    CreatedSharePassModel? pass;
    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.createSharePass(profileId, body);
      if (_isSuccess(res) && res.response?.data is Map) {
        pass = CreatedSharePassModel.fromJson(
          Map<String, dynamic>.from(res.response!.data as Map),
        );
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isCreatingShare = false;
      notifyListeners();
    }
    return pass;
  }

  Future<bool> revokeSharePass(int tokenId) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isRevokingShare) return false;
    _isRevokingShare = true;
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .revokeSharePass(profileId, tokenId);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'share_link_revoked'));
        await loadProfileDetail(profileId, silent: true);
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isRevokingShare = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> refreshAccessLogs() async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isLoadingLogs) return;
    _isLoadingLogs = true;
    notifyListeners();

    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.getAccessLogs(profileId);
      if (_isSuccess(res) && res.response?.data is Map) {
        final dynamic raw = (res.response!.data as Map)['logs'];
        final List<PatientAccessLogModel> logs = <PatientAccessLogModel>[];
        if (raw is List) {
          for (final dynamic item in raw) {
            if (item is Map) {
              logs.add(
                PatientAccessLogModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              );
            }
          }
        }
        if (_currentDetail != null) {
          _currentDetail = _currentDetail!.copyWith(recentAccessLogs: logs);
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _isLoadingLogs = false;
      notifyListeners();
    }
  }

  Future<void> loadChronicAlerts({bool silent = true}) async {
    if (_isLoadingAlerts) return;
    _isLoadingAlerts = true;
    if (!silent) {
      notifyListeners();
    }

    try {
      final ApiResponseModel res =
          await patientProfileServiceInterface.getChronicAlerts();
      if (_isSuccess(res) && res.response?.data is Map) {
        final ChronicAlertsSummaryModel parsed =
            ChronicAlertsSummaryModel.fromJson(
          Map<String, dynamic>.from(res.response!.data as Map),
        );
        _alertsSummary = parsed;
        if (_currentDetail != null) {
          _currentDetail = _currentDetail!.copyWith(alertsSummary: parsed);
        }
      } else if (!silent) {
        ApiChecker.checkApi(res);
      }
    } catch (_) {
      // Ignore passive background refresh errors.
    } finally {
      _isLoadingAlerts = false;
      notifyListeners();
    }
  }

  Future<bool> markMedicationRefilled({
    required int profileId,
    required int medicationId,
    String? refilledDate,
  }) async {
    if (_processingAlertMedicationIds.contains(medicationId)) return false;
    _processingAlertMedicationIds.add(medicationId);
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .markMedicationRefilled(
        profileId,
        medicationId,
        refilledDate: refilledDate,
      );
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'medication_refilled_success'));
        if (_activeProfileId != null) {
          await loadProfileDetail(_activeProfileId!, silent: true);
        } else {
          await loadChronicAlerts(silent: true);
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _processingAlertMedicationIds.remove(medicationId);
      notifyListeners();
    }
    return ok;
  }

  Future<bool> snoozeMedicationAlert({
    required int profileId,
    required int medicationId,
    required int days,
  }) async {
    if (_processingAlertMedicationIds.contains(medicationId)) return false;
    _processingAlertMedicationIds.add(medicationId);
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .snoozeMedicationAlert(profileId, medicationId, days);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'alert_snoozed_success'));
        if (_activeProfileId != null) {
          await loadProfileDetail(_activeProfileId!, silent: true);
        } else {
          await loadChronicAlerts(silent: true);
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _processingAlertMedicationIds.remove(medicationId);
      notifyListeners();
    }
    return ok;
  }

  Future<bool> dismissMedicationAlert({
    required int profileId,
    required int medicationId,
  }) async {
    if (_processingAlertMedicationIds.contains(medicationId)) return false;
    _processingAlertMedicationIds.add(medicationId);
    notifyListeners();

    bool ok = false;
    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .dismissMedicationAlert(profileId, medicationId);
      if (_isSuccess(res)) {
        ok = true;
        _showToast(_extractServerMessage(res, 'alert_dismissed_success'));
        if (_activeProfileId != null) {
          await loadProfileDetail(_activeProfileId!, silent: true);
        } else {
          await loadChronicAlerts(silent: true);
        }
      } else {
        ApiChecker.checkApi(res);
      }
    } finally {
      _processingAlertMedicationIds.remove(medicationId);
      notifyListeners();
    }
    return ok;
  }

  Future<String?> exportPdfToTempFile({required String lang}) async {
    final int? profileId = _activeProfileId;
    if (profileId == null || _isExportingPdf) return null;
    if (kIsWeb) {
      _showTranslatedToast(
        'pdf_export_mobile_only',
        'PDF export is available on mobile devices.',
        isError: true,
      );
      return null;
    }

    _isExportingPdf = true;
    notifyListeners();

    try {
      final ApiResponseModel res = await patientProfileServiceInterface
          .exportPdf(profileId, lang: lang);
      if (_isSuccess(res)) {
        final dynamic rawData = res.response?.data;
        final List<int> bytes = rawData is Uint8List
            ? rawData
            : (rawData is List<int>
                ? rawData
                : (rawData is List ? List<int>.from(rawData) : <int>[]));

        if (bytes.isEmpty) {
          _showTranslatedToast(
            'pdf_export_failed',
            'Failed to export PDF',
            isError: true,
          );
          return null;
        }

        final Directory tempDir = await getTemporaryDirectory();
        final String safeName =
            'm3aak_health_file_${profileId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
        final String filePath = p.join(tempDir.path, safeName);
        final File outFile = File(filePath);
        await outFile.writeAsBytes(bytes, flush: true);
        return filePath;
      } else {
        ApiChecker.checkApi(res);
        return null;
      }
    } catch (_) {
      _showTranslatedToast(
        'pdf_export_failed',
        'Failed to export PDF',
        isError: true,
      );
      return null;
    } finally {
      _isExportingPdf = false;
      notifyListeners();
    }
  }
}
