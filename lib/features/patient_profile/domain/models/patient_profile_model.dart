import 'dart:typed_data';

bool _parseBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final String v = value.trim().toLowerCase();
    if (v == 'true' || v == '1' || v == 'yes') return true;
    if (v == 'false' || v == '0' || v == 'no') return false;
  }
  return fallback;
}

int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double? _parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

String? _parseString(dynamic value) {
  if (value == null) return null;
  final String str = value.toString().trim();
  return str.isEmpty ? null : str;
}

List<String> _parseStringList(dynamic value) {
  if (value is List) {
    return value
        .map((e) => e?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
  }
  return <String>[];
}

Map<String, bool> _parseBoolMap(dynamic value) {
  final Map<String, bool> result = <String, bool>{};
  if (value is Map) {
    value.forEach((dynamic k, dynamic v) {
      if (k != null) {
        result[k.toString()] = _parseBool(v);
      }
    });
  }
  return result;
}

class PatientUploadFile {
  final String name;
  final String? path;
  final Uint8List? bytes;
  final int sizeBytes;
  final String extension;

  const PatientUploadFile({
    required this.name,
    this.path,
    this.bytes,
    required this.sizeBytes,
    required this.extension,
  });

  bool get isPdf => extension.toLowerCase() == 'pdf';
}

class PatientProfileListResponseModel {
  final bool enabled;
  final List<PatientProfileModel> profiles;
  final int? activeProfileId;

  const PatientProfileListResponseModel({
    required this.enabled,
    required this.profiles,
    this.activeProfileId,
  });

  factory PatientProfileListResponseModel.fromJson(Map<String, dynamic> json) {
    final List<PatientProfileModel> parsedProfiles = <PatientProfileModel>[];
    if (json['profiles'] is List) {
      for (final dynamic item in json['profiles'] as List) {
        if (item is Map<String, dynamic>) {
          parsedProfiles.add(PatientProfileModel.fromJson(item));
        } else if (item is Map) {
          parsedProfiles.add(
            PatientProfileModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return PatientProfileListResponseModel(
      enabled: _parseBool(json['enabled'], fallback: true),
      profiles: parsedProfiles,
      activeProfileId: _parseInt(json['active_profile_id']),
    );
  }
}

class PatientProfileModel {
  final int id;
  final int? userId;
  final String fullName;
  final String relation;
  final bool isPrimary;
  final String? gender;
  final String? dateOfBirth;
  final int? ageYears;
  final String? bloodType;
  final double? weightKg;
  final double? heightCm;
  final bool isPregnant;
  final bool isBreastfeeding;
  final List<String> chronicConditions;
  final List<String> drugAllergies;
  final List<String> foodAllergies;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final String? medicalNotes;
  final bool shareWithPharmacist;
  final String? consentAcceptedAt;
  final bool hasCriticalAlerts;
  final int activeMedicationsCount;
  final int documentsCount;

  const PatientProfileModel({
    required this.id,
    this.userId,
    required this.fullName,
    this.relation = 'self',
    this.isPrimary = false,
    this.gender,
    this.dateOfBirth,
    this.ageYears,
    this.bloodType,
    this.weightKg,
    this.heightCm,
    this.isPregnant = false,
    this.isBreastfeeding = false,
    this.chronicConditions = const <String>[],
    this.drugAllergies = const <String>[],
    this.foodAllergies = const <String>[],
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.medicalNotes,
    this.shareWithPharmacist = false,
    this.consentAcceptedAt,
    this.hasCriticalAlerts = false,
    this.activeMedicationsCount = 0,
    this.documentsCount = 0,
  });

  factory PatientProfileModel.fromJson(Map<String, dynamic> json) {
    final List<String> drugAllergies = _parseStringList(json['drug_allergies']);
    final List<String> chronicConditions =
        _parseStringList(json['chronic_conditions']);
    final bool isPregnant = _parseBool(json['is_pregnant']);
    final bool isBreastfeeding = _parseBool(json['is_breastfeeding']);
    final bool fallbackCritical = drugAllergies.isNotEmpty ||
        chronicConditions.isNotEmpty ||
        isPregnant ||
        isBreastfeeding;

    return PatientProfileModel(
      id: _parseInt(json['id']) ?? 0,
      userId: _parseInt(json['user_id']),
      fullName: _parseString(json['full_name']) ?? '',
      relation: _parseString(json['relation']) ?? 'self',
      isPrimary: _parseBool(json['is_primary']),
      gender: _parseString(json['gender']),
      dateOfBirth: _parseString(json['date_of_birth']),
      ageYears: _parseInt(json['age_years']),
      bloodType: _parseString(json['blood_type']),
      weightKg: _parseDouble(json['weight_kg']),
      heightCm: _parseDouble(json['height_cm']),
      isPregnant: isPregnant,
      isBreastfeeding: isBreastfeeding,
      chronicConditions: chronicConditions,
      drugAllergies: drugAllergies,
      foodAllergies: _parseStringList(json['food_allergies']),
      emergencyContactName: _parseString(json['emergency_contact_name']),
      emergencyContactPhone: _parseString(json['emergency_contact_phone']),
      medicalNotes: _parseString(json['medical_notes']),
      shareWithPharmacist: _parseBool(json['share_with_pharmacist']),
      consentAcceptedAt: _parseString(json['consent_accepted_at']),
      hasCriticalAlerts: _parseBool(
        json['has_critical_alerts'],
        fallback: fallbackCritical,
      ),
      activeMedicationsCount: _parseInt(json['active_medications_count']) ?? 0,
      documentsCount: _parseInt(json['documents_count']) ?? 0,
    );
  }

  Map<String, dynamic> toPayload() {
    return <String, dynamic>{
      'full_name': fullName.trim(),
      'relation': relation,
      'is_primary': isPrimary,
      'gender': gender,
      'date_of_birth': dateOfBirth,
      'blood_type': bloodType,
      'weight_kg': weightKg,
      'height_cm': heightCm,
      'is_pregnant': gender == 'female' ? isPregnant : false,
      'is_breastfeeding': gender == 'female' ? isBreastfeeding : false,
      'chronic_conditions': chronicConditions,
      'drug_allergies': drugAllergies,
      'food_allergies': foodAllergies,
      'emergency_contact_name': emergencyContactName,
      'emergency_contact_phone': emergencyContactPhone,
      'medical_notes': medicalNotes,
      'share_with_pharmacist': shareWithPharmacist,
    };
  }

  PatientProfileModel copyWith({
    int? id,
    int? userId,
    String? fullName,
    String? relation,
    bool? isPrimary,
    String? gender,
    String? dateOfBirth,
    int? ageYears,
    String? bloodType,
    double? weightKg,
    double? heightCm,
    bool? isPregnant,
    bool? isBreastfeeding,
    List<String>? chronicConditions,
    List<String>? drugAllergies,
    List<String>? foodAllergies,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? medicalNotes,
    bool? shareWithPharmacist,
    String? consentAcceptedAt,
    bool? hasCriticalAlerts,
    int? activeMedicationsCount,
    int? documentsCount,
  }) {
    return PatientProfileModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      relation: relation ?? this.relation,
      isPrimary: isPrimary ?? this.isPrimary,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      ageYears: ageYears ?? this.ageYears,
      bloodType: bloodType ?? this.bloodType,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      isPregnant: isPregnant ?? this.isPregnant,
      isBreastfeeding: isBreastfeeding ?? this.isBreastfeeding,
      chronicConditions: chronicConditions ?? this.chronicConditions,
      drugAllergies: drugAllergies ?? this.drugAllergies,
      foodAllergies: foodAllergies ?? this.foodAllergies,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      medicalNotes: medicalNotes ?? this.medicalNotes,
      shareWithPharmacist: shareWithPharmacist ?? this.shareWithPharmacist,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      hasCriticalAlerts: hasCriticalAlerts ?? this.hasCriticalAlerts,
      activeMedicationsCount:
          activeMedicationsCount ?? this.activeMedicationsCount,
      documentsCount: documentsCount ?? this.documentsCount,
    );
  }
}

class PatientMedicationModel {
  final int id;
  final int? patientProfileId;
  final int? productId;
  final String? productSlug;
  final bool canReorder;
  final int? orderId;
  final int? prescriptionId;
  final String source;
  final String medicineName;
  final String? activeIngredient;
  final String? dosage;
  final String? frequency;
  final String? quantity;
  final String? pharmacyName;
  final bool isChronic;
  final int? refillIntervalDays;
  final String? nextRefillDate;
  final bool refillReminderEnabled;
  final int remindBeforeDays;
  final int reminderPreferredHour;
  final String? snoozedUntil;
  final String? lastRefilledAt;
  final bool doseReminderEnabled;
  final List<String> doseTimes;
  final int? daysUntilRefill;
  final String refillUrgency;
  final String status;
  final String? startedAt;
  final String? endedAt;
  final String? dispensedAt;
  final String? pharmacistNote;
  final String? patientNote;
  final bool hiddenByPatient;
  final String? createdAt;

  const PatientMedicationModel({
    required this.id,
    this.patientProfileId,
    this.productId,
    this.productSlug,
    this.canReorder = false,
    this.orderId,
    this.prescriptionId,
    this.source = 'manual',
    required this.medicineName,
    this.activeIngredient,
    this.dosage,
    this.frequency,
    this.quantity,
    this.pharmacyName,
    this.isChronic = false,
    this.refillIntervalDays,
    this.nextRefillDate,
    this.refillReminderEnabled = false,
    this.remindBeforeDays = 3,
    this.reminderPreferredHour = 10,
    this.snoozedUntil,
    this.lastRefilledAt,
    this.doseReminderEnabled = false,
    this.doseTimes = const <String>[],
    this.daysUntilRefill,
    this.refillUrgency = 'none',
    this.status = 'active',
    this.startedAt,
    this.endedAt,
    this.dispensedAt,
    this.pharmacistNote,
    this.patientNote,
    this.hiddenByPatient = false,
    this.createdAt,
  });

  factory PatientMedicationModel.fromJson(Map<String, dynamic> json) {
    final int parsedRemindBefore = _parseInt(json['remind_before_days']) ?? 3;
    final int parsedPreferredHour =
        _parseInt(json['reminder_preferred_hour']) ?? 10;

    return PatientMedicationModel(
      id: _parseInt(json['id']) ?? 0,
      patientProfileId: _parseInt(json['patient_profile_id']),
      productId: _parseInt(json['product_id']),
      productSlug: _parseString(json['product_slug']),
      canReorder: _parseBool(json['can_reorder']),
      orderId: _parseInt(json['order_id']),
      prescriptionId: _parseInt(json['prescription_id']),
      source: _parseString(json['source']) ?? 'manual',
      medicineName: _parseString(json['medicine_name']) ?? '',
      activeIngredient: _parseString(json['active_ingredient']),
      dosage: _parseString(json['dosage']),
      frequency: _parseString(json['frequency']),
      quantity: _parseString(json['quantity']),
      pharmacyName: _parseString(json['pharmacy_name']),
      isChronic: _parseBool(json['is_chronic']),
      refillIntervalDays: _parseInt(json['refill_interval_days']),
      nextRefillDate: _parseString(json['next_refill_date']),
      refillReminderEnabled: _parseBool(json['refill_reminder_enabled']),
      remindBeforeDays: parsedRemindBefore.clamp(1, 14),
      reminderPreferredHour: parsedPreferredHour.clamp(8, 21),
      snoozedUntil: _parseString(json['snoozed_until']),
      lastRefilledAt: _parseString(json['last_refilled_at']),
      doseReminderEnabled: _parseBool(json['dose_reminder_enabled']),
      doseTimes: _parseStringList(json['dose_times']),
      daysUntilRefill: _parseInt(json['days_until_refill']),
      refillUrgency: _parseString(json['refill_urgency']) ?? 'none',
      status: _parseString(json['status']) ?? 'active',
      startedAt: _parseString(json['started_at']),
      endedAt: _parseString(json['ended_at']),
      dispensedAt: _parseString(json['dispensed_at']),
      pharmacistNote: _parseString(json['pharmacist_note']),
      patientNote: _parseString(json['patient_note']),
      hiddenByPatient: _parseBool(json['hidden_by_patient']),
      createdAt: _parseString(json['created_at']),
    );
  }
}

class ChronicRefillAlertModel {
  final int alertId;
  final int patientProfileId;
  final String profileName;
  final String profileRelation;
  final int medicationId;
  final String medicineName;
  final String? dosage;
  final String? frequency;
  final int? productId;
  final String? productSlug;
  final bool canReorder;
  final int? refillIntervalDays;
  final String? nextRefillDate;
  final int? daysUntilRefill;
  final String urgency;
  final String? snoozedUntil;
  final bool doseReminderEnabled;
  final List<String> doseTimes;

  const ChronicRefillAlertModel({
    required this.alertId,
    required this.patientProfileId,
    required this.profileName,
    this.profileRelation = 'self',
    required this.medicationId,
    required this.medicineName,
    this.dosage,
    this.frequency,
    this.productId,
    this.productSlug,
    this.canReorder = false,
    this.refillIntervalDays,
    this.nextRefillDate,
    this.daysUntilRefill,
    this.urgency = 'none',
    this.snoozedUntil,
    this.doseReminderEnabled = false,
    this.doseTimes = const <String>[],
  });

  factory ChronicRefillAlertModel.fromJson(Map<String, dynamic> json) {
    return ChronicRefillAlertModel(
      alertId: _parseInt(json['alert_id']) ?? _parseInt(json['id']) ?? 0,
      patientProfileId: _parseInt(json['patient_profile_id']) ?? 0,
      profileName: _parseString(json['profile_name']) ?? '',
      profileRelation: _parseString(json['profile_relation']) ?? 'self',
      medicationId: _parseInt(json['medication_id']) ?? 0,
      medicineName: _parseString(json['medicine_name']) ?? '',
      dosage: _parseString(json['dosage']),
      frequency: _parseString(json['frequency']),
      productId: _parseInt(json['product_id']),
      productSlug: _parseString(json['product_slug']),
      canReorder: _parseBool(json['can_reorder']),
      refillIntervalDays: _parseInt(json['refill_interval_days']),
      nextRefillDate: _parseString(json['next_refill_date']),
      daysUntilRefill: _parseInt(json['days_until_refill']),
      urgency: _parseString(json['urgency']) ?? 'none',
      snoozedUntil: _parseString(json['snoozed_until']),
      doseReminderEnabled: _parseBool(json['dose_reminder_enabled']),
      doseTimes: _parseStringList(json['dose_times']),
    );
  }
}

class ChronicAlertsCountsModel {
  final int total;
  final int overdue;
  final int dueToday;
  final int upcoming;

  const ChronicAlertsCountsModel({
    this.total = 0,
    this.overdue = 0,
    this.dueToday = 0,
    this.upcoming = 0,
  });

  factory ChronicAlertsCountsModel.fromJson(Map<String, dynamic> json) {
    return ChronicAlertsCountsModel(
      total: _parseInt(json['total']) ?? 0,
      overdue: _parseInt(json['overdue']) ?? 0,
      dueToday: _parseInt(json['due_today']) ?? 0,
      upcoming: _parseInt(json['upcoming']) ?? 0,
    );
  }
}

class ChronicAlertsSummaryModel {
  final bool enabled;
  final ChronicAlertsCountsModel counts;
  final List<ChronicRefillAlertModel> alerts;

  const ChronicAlertsSummaryModel({
    this.enabled = false,
    this.counts = const ChronicAlertsCountsModel(),
    this.alerts = const <ChronicRefillAlertModel>[],
  });

  int get dueCount => !enabled
      ? 0
      : (counts.total > 0 ? counts.total : alerts.length);

  bool get hasAlerts => enabled && alerts.isNotEmpty;

  factory ChronicAlertsSummaryModel.fromJson(Map<String, dynamic> json) {
    final List<ChronicRefillAlertModel> parsedAlerts =
        <ChronicRefillAlertModel>[];
    if (json['alerts'] is List) {
      for (final dynamic item in json['alerts'] as List) {
        if (item is Map) {
          parsedAlerts.add(
            ChronicRefillAlertModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final ChronicAlertsCountsModel parsedCounts = json['counts'] is Map
        ? ChronicAlertsCountsModel.fromJson(
            Map<String, dynamic>.from(json['counts'] as Map),
          )
        : ChronicAlertsCountsModel(total: parsedAlerts.length);

    return ChronicAlertsSummaryModel(
      enabled: _parseBool(json['enabled'], fallback: false),
      counts: parsedCounts,
      alerts: parsedAlerts,
    );
  }
}

class PatientDocumentFileModel {
  final String fileName;
  final String extension;
  final bool isPdf;
  final String? url;
  final int? status;

  const PatientDocumentFileModel({
    required this.fileName,
    required this.extension,
    required this.isPdf,
    this.url,
    this.status,
  });

  factory PatientDocumentFileModel.fromJson(Map<String, dynamic> json) {
    final String ext =
        (_parseString(json['extension']) ?? '').toLowerCase();
    return PatientDocumentFileModel(
      fileName: _parseString(json['file_name']) ?? 'file',
      extension: ext,
      isPdf: _parseBool(json['is_pdf'], fallback: ext == 'pdf'),
      url: _parseString(json['url']) ?? _parseString(json['path']),
      status: _parseInt(json['status']),
    );
  }
}

class PatientDocumentModel {
  final int id;
  final int? patientProfileId;
  final String documentType;
  final String title;
  final String? doctorName;
  final String? facilityName;
  final String? documentDate;
  final String? notes;
  final List<PatientDocumentFileModel> files;
  final String? createdAt;

  const PatientDocumentModel({
    required this.id,
    this.patientProfileId,
    this.documentType = 'other',
    required this.title,
    this.doctorName,
    this.facilityName,
    this.documentDate,
    this.notes,
    this.files = const <PatientDocumentFileModel>[],
    this.createdAt,
  });

  factory PatientDocumentModel.fromJson(Map<String, dynamic> json) {
    final List<PatientDocumentFileModel> parsedFiles =
        <PatientDocumentFileModel>[];
    if (json['files'] is List) {
      for (final dynamic item in json['files'] as List) {
        if (item is Map) {
          parsedFiles.add(
            PatientDocumentFileModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return PatientDocumentModel(
      id: _parseInt(json['id']) ?? 0,
      patientProfileId: _parseInt(json['patient_profile_id']),
      documentType: _parseString(json['document_type']) ?? 'other',
      title: _parseString(json['title']) ?? '',
      doctorName: _parseString(json['doctor_name']),
      facilityName: _parseString(json['facility_name']),
      documentDate: _parseString(json['document_date']),
      notes: _parseString(json['notes']),
      files: parsedFiles,
      createdAt: _parseString(json['created_at']),
    );
  }
}

class PatientPrescriptionSummaryModel {
  final int id;
  final String status;
  final String? notes;
  final String? adminNote;
  final String? createdAt;
  final List<String> imageUrls;

  const PatientPrescriptionSummaryModel({
    required this.id,
    this.status = 'pending',
    this.notes,
    this.adminNote,
    this.createdAt,
    this.imageUrls = const <String>[],
  });

  factory PatientPrescriptionSummaryModel.fromJson(Map<String, dynamic> json) {
    final List<String> urls = <String>[];
    final dynamic rawImages = json['images'] ?? json['images_full_url'];
    if (rawImages is List) {
      for (final dynamic item in rawImages) {
        if (item is String && item.trim().isNotEmpty) {
          urls.add(item.trim());
        } else if (item is Map) {
          final String? u =
              _parseString(item['url']) ?? _parseString(item['path']);
          if (u != null) urls.add(u);
        }
      }
    }
    return PatientPrescriptionSummaryModel(
      id: _parseInt(json['id']) ?? 0,
      status: _parseString(json['status']) ?? 'pending',
      notes: _parseString(json['notes']),
      adminNote: _parseString(json['admin_note']),
      createdAt: _parseString(json['created_at']),
      imageUrls: urls,
    );
  }
}

class PatientShareTokenModel {
  final int id;
  final int? patientProfileId;
  final String shortCode;
  final String? label;
  final bool requiresPin;
  final Map<String, bool> scope;
  final String? expiresAt;
  final int? maxViews;
  final int viewsCount;
  final bool isActive;
  final String? lastAccessedAt;
  final String? createdAt;

  const PatientShareTokenModel({
    required this.id,
    this.patientProfileId,
    required this.shortCode,
    this.label,
    this.requiresPin = false,
    this.scope = const <String, bool>{},
    this.expiresAt,
    this.maxViews,
    this.viewsCount = 0,
    this.isActive = true,
    this.lastAccessedAt,
    this.createdAt,
  });

  factory PatientShareTokenModel.fromJson(Map<String, dynamic> json) {
    return PatientShareTokenModel(
      id: _parseInt(json['id']) ?? 0,
      patientProfileId: _parseInt(json['patient_profile_id']),
      shortCode: _parseString(json['short_code']) ?? '',
      label: _parseString(json['label']),
      requiresPin: _parseBool(json['requires_pin']),
      scope: _parseBoolMap(json['scope']),
      expiresAt: _parseString(json['expires_at']),
      maxViews: _parseInt(json['max_views']),
      viewsCount: _parseInt(json['views_count']) ?? 0,
      isActive: _parseBool(json['is_active'], fallback: true),
      lastAccessedAt: _parseString(json['last_accessed_at']),
      createdAt: _parseString(json['created_at']),
    );
  }
}

class CreatedSharePassModel {
  final String? message;
  final int tokenId;
  final String shareUrl;
  final String shortCode;
  final String? pin;
  final String qrSvg;
  final String? expiresAt;
  final Map<String, bool> scope;

  const CreatedSharePassModel({
    this.message,
    required this.tokenId,
    required this.shareUrl,
    required this.shortCode,
    this.pin,
    required this.qrSvg,
    this.expiresAt,
    this.scope = const <String, bool>{},
  });

  factory CreatedSharePassModel.fromJson(Map<String, dynamic> json) {
    return CreatedSharePassModel(
      message: _parseString(json['message']),
      tokenId: _parseInt(json['token_id']) ?? _parseInt(json['id']) ?? 0,
      shareUrl: _parseString(json['share_url']) ?? '',
      shortCode: _parseString(json['short_code']) ?? '',
      pin: _parseString(json['pin']),
      qrSvg: (json['qr_svg'] ?? '').toString(),
      expiresAt: _parseString(json['expires_at']),
      scope: _parseBoolMap(json['scope']),
    );
  }
}

class PatientAccessLogModel {
  final int id;
  final String actorType;
  final String? actorLabel;
  final List<String> viewedSections;
  final String? accessedAt;

  const PatientAccessLogModel({
    required this.id,
    required this.actorType,
    this.actorLabel,
    this.viewedSections = const <String>[],
    this.accessedAt,
  });

  factory PatientAccessLogModel.fromJson(Map<String, dynamic> json) {
    return PatientAccessLogModel(
      id: _parseInt(json['id']) ?? 0,
      actorType: _parseString(json['actor_type']) ?? 'unknown',
      actorLabel: _parseString(json['actor_label']),
      viewedSections: _parseStringList(json['viewed_sections']),
      accessedAt: _parseString(json['accessed_at']),
    );
  }
}

class PatientProfileDetailModel {
  final PatientProfileModel profile;
  final List<PatientMedicationModel> activeMedications;
  final List<PatientMedicationModel> pastMedications;
  final List<PatientPrescriptionSummaryModel> prescriptions;
  final List<PatientDocumentModel> documents;
  final List<PatientShareTokenModel> activeShares;
  final List<PatientAccessLogModel> recentAccessLogs;
  final ChronicAlertsSummaryModel? alertsSummary;

  const PatientProfileDetailModel({
    required this.profile,
    this.activeMedications = const <PatientMedicationModel>[],
    this.pastMedications = const <PatientMedicationModel>[],
    this.prescriptions = const <PatientPrescriptionSummaryModel>[],
    this.documents = const <PatientDocumentModel>[],
    this.activeShares = const <PatientShareTokenModel>[],
    this.recentAccessLogs = const <PatientAccessLogModel>[],
    this.alertsSummary,
  });

  factory PatientProfileDetailModel.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> profileMap = json['profile'] is Map
        ? Map<String, dynamic>.from(json['profile'] as Map)
        : <String, dynamic>{};

    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) builder,
    ) {
      final List<T> items = <T>[];
      if (raw is List) {
        for (final dynamic item in raw) {
          if (item is Map) {
            items.add(builder(Map<String, dynamic>.from(item)));
          }
        }
      }
      return items;
    }

    return PatientProfileDetailModel(
      profile: PatientProfileModel.fromJson(profileMap),
      activeMedications: parseList(
        json['active_medications'],
        PatientMedicationModel.fromJson,
      ),
      pastMedications: parseList(
        json['past_medications'],
        PatientMedicationModel.fromJson,
      ),
      prescriptions: parseList(
        json['prescriptions'],
        PatientPrescriptionSummaryModel.fromJson,
      ),
      documents: parseList(
        json['documents'],
        PatientDocumentModel.fromJson,
      ),
      activeShares: parseList(
        json['active_shares'],
        PatientShareTokenModel.fromJson,
      ),
      recentAccessLogs: parseList(
        json['recent_access_logs'],
        PatientAccessLogModel.fromJson,
      ),
      alertsSummary: json['alerts_summary'] is Map
          ? ChronicAlertsSummaryModel.fromJson(
              Map<String, dynamic>.from(json['alerts_summary'] as Map),
            )
          : null,
    );
  }

  PatientProfileDetailModel copyWith({
    PatientProfileModel? profile,
    List<PatientMedicationModel>? activeMedications,
    List<PatientMedicationModel>? pastMedications,
    List<PatientPrescriptionSummaryModel>? prescriptions,
    List<PatientDocumentModel>? documents,
    List<PatientShareTokenModel>? activeShares,
    List<PatientAccessLogModel>? recentAccessLogs,
    ChronicAlertsSummaryModel? alertsSummary,
  }) {
    return PatientProfileDetailModel(
      profile: profile ?? this.profile,
      activeMedications: activeMedications ?? this.activeMedications,
      pastMedications: pastMedications ?? this.pastMedications,
      prescriptions: prescriptions ?? this.prescriptions,
      documents: documents ?? this.documents,
      activeShares: activeShares ?? this.activeShares,
      recentAccessLogs: recentAccessLogs ?? this.recentAccessLogs,
      alertsSummary: alertsSummary ?? this.alertsSummary,
    );
  }
}

class MedicineSuggestionModel {
  final int id;
  final String name;
  final String? slug;
  final String? code;
  final String? medicianNumber;
  final double? unitPrice;

  const MedicineSuggestionModel({
    required this.id,
    required this.name,
    this.slug,
    this.code,
    this.medicianNumber,
    this.unitPrice,
  });

  factory MedicineSuggestionModel.fromJson(Map<String, dynamic> json) {
    return MedicineSuggestionModel(
      id: _parseInt(json['id']) ?? 0,
      name: _parseString(json['name']) ?? '',
      slug: _parseString(json['slug']),
      code: _parseString(json['code']),
      medicianNumber: _parseString(json['medician_number']),
      unitPrice: _parseDouble(json['unit_price']),
    );
  }
}
