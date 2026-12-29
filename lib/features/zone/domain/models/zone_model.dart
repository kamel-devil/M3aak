export 'package:kk_thotix_m3aak/features/zone/domain/models/sub_zone_model.dart';

String? _cleanString(dynamic value) {
  if (value == null) return null;
  final String trimmed = value.toString().trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
    return null;
  }
  return trimmed;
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

bool _parseBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final String normalized = value.toString().trim().toLowerCase();
  if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
    return true;
  }
  if (normalized == 'false' || normalized == '0' || normalized == 'no') {
    return false;
  }
  return fallback;
}

/// Per-zone contact metadata returned inside `zone.contact`.
class ZoneContactModel {
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? address;
  final String? addressAr;
  final String? addressEn;
  final String? workingHours;
  final String? workingHoursAr;
  final String? workingHoursEn;
  final String? supportNote;
  final bool hasCustomContact;

  const ZoneContactModel({
    this.phone,
    this.whatsapp,
    this.email,
    this.address,
    this.addressAr,
    this.addressEn,
    this.workingHours,
    this.workingHoursAr,
    this.workingHoursEn,
    this.supportNote,
    this.hasCustomContact = false,
  });

  factory ZoneContactModel.fromJson(Map<String, dynamic> json) {
    return ZoneContactModel(
      phone: _cleanString(json['phone']),
      whatsapp: _cleanString(json['whatsapp']),
      email: _cleanString(json['email']),
      address: _cleanString(json['address']),
      addressAr: _cleanString(json['address_ar']),
      addressEn: _cleanString(json['address_en']),
      workingHours: _cleanString(json['working_hours']),
      workingHoursAr: _cleanString(json['working_hours_ar']),
      workingHoursEn: _cleanString(json['working_hours_en']),
      supportNote: _cleanString(json['support_note']),
      hasCustomContact: _parseBool(json['has_custom_contact']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'phone': phone,
        'whatsapp': whatsapp,
        'email': email,
        'address': address,
        'address_ar': addressAr,
        'address_en': addressEn,
        'working_hours': workingHours,
        'working_hours_ar': workingHoursAr,
        'working_hours_en': workingHoursEn,
        'support_note': supportNote,
        'has_custom_contact': hasCustomContact,
      };

  /// Best phone number to call for this zone (falls back to WhatsApp if phone is absent).
  String? get effectivePhone => _cleanString(phone) ?? _cleanString(whatsapp);

  /// Best WhatsApp number for this zone (falls back to phone if WhatsApp is absent).
  String? get effectiveWhatsApp => _cleanString(whatsapp) ?? _cleanString(phone);

  String? localizedAddress(bool isArabic) {
    if (isArabic) {
      return _cleanString(addressAr) ??
          _cleanString(address) ??
          _cleanString(addressEn);
    }
    return _cleanString(addressEn) ??
        _cleanString(address) ??
        _cleanString(addressAr);
  }

  String? localizedWorkingHours(bool isArabic) {
    if (isArabic) {
      return _cleanString(workingHoursAr) ??
          _cleanString(workingHours) ??
          _cleanString(workingHoursEn);
    }
    return _cleanString(workingHoursEn) ??
        _cleanString(workingHours) ??
        _cleanString(workingHoursAr);
  }

  bool get hasAnyContact =>
      effectivePhone != null ||
      effectiveWhatsApp != null ||
      _cleanString(email) != null ||
      localizedAddress(true) != null ||
      localizedWorkingHours(true) != null ||
      _cleanString(supportNote) != null;
}

/// Geographic delivery zone model matching the locked `/api/v1/zones` contract.
class ZoneModel {
  final int id;
  final String code;
  final String name;
  final String? nameAr;
  final String? nameEn;
  final String? slug;
  final String? governorate;
  final String? governorateAr;
  final String? governorateEn;
  final double? centerLat;
  final double? centerLng;
  final bool isDefault;
  final bool isActive;
  final int pharmaciesCount;
  final ZoneContactModel? contact;
  final double? distanceKm;

  const ZoneModel({
    required this.id,
    this.code = '',
    this.name = '',
    this.nameAr,
    this.nameEn,
    this.slug,
    this.governorate,
    this.governorateAr,
    this.governorateEn,
    this.centerLat,
    this.centerLng,
    this.isDefault = false,
    this.isActive = true,
    this.pharmaciesCount = 0,
    this.contact,
    this.distanceKm,
  });

  factory ZoneModel.fromJson(Map<String, dynamic> json) {
    // Support wrapper shape `{ "zone": {...}, "distance_km": 12.5 }` in nearest_zones.
    final Map<String, dynamic> source =
        json['zone'] is Map<String, dynamic> && json['id'] == null
            ? json['zone'] as Map<String, dynamic>
            : json;

    final dynamic rawContact = source['contact'];
    final ZoneContactModel? parsedContact = rawContact is Map<String, dynamic>
        ? ZoneContactModel.fromJson(rawContact)
        : null;

    return ZoneModel(
      id: _parseInt(source['id']) ?? 0,
      code: _cleanString(source['code']) ?? '',
      name: _cleanString(source['name']) ??
          _cleanString(source['name_ar']) ??
          _cleanString(source['name_en']) ??
          '',
      nameAr: _cleanString(source['name_ar']),
      nameEn: _cleanString(source['name_en']),
      slug: _cleanString(source['slug']),
      governorate: _cleanString(source['governorate']),
      governorateAr: _cleanString(source['governorate_ar']),
      governorateEn: _cleanString(source['governorate_en']),
      centerLat: _parseDouble(source['center_lat']),
      centerLng: _parseDouble(source['center_lng']),
      isDefault: _parseBool(source['is_default']),
      isActive: _parseBool(source['is_active'], fallback: true),
      pharmaciesCount: _parseInt(source['pharmacies_count']) ?? 0,
      contact: parsedContact,
      distanceKm:
          _parseDouble(json['distance_km']) ?? _parseDouble(source['distance_km']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'code': code,
        'name': name,
        'name_ar': nameAr,
        'name_en': nameEn,
        'slug': slug,
        'governorate': governorate,
        'governorate_ar': governorateAr,
        'governorate_en': governorateEn,
        'center_lat': centerLat,
        'center_lng': centerLng,
        'is_default': isDefault,
        'is_active': isActive,
        'pharmacies_count': pharmaciesCount,
        'contact': contact?.toJson(),
        if (distanceKm != null) 'distance_km': distanceKm,
      };

  String localizedName(bool isArabic) {
    if (isArabic) {
      return _cleanString(nameAr) ??
          _cleanString(name) ??
          _cleanString(nameEn) ??
          code;
    }
    return _cleanString(nameEn) ??
        _cleanString(name) ??
        _cleanString(nameAr) ??
        code;
  }

  String localizedGovernorate(bool isArabic) {
    if (isArabic) {
      return _cleanString(governorateAr) ??
          _cleanString(governorate) ??
          _cleanString(governorateEn) ??
          '';
    }
    return _cleanString(governorateEn) ??
        _cleanString(governorate) ??
        _cleanString(governorateAr) ??
        '';
  }

  String? localizedAddress(bool isArabic) =>
      contact?.localizedAddress(isArabic);

  String? localizedWorkingHours(bool isArabic) =>
      contact?.localizedWorkingHours(isArabic);

  /// Grammatically accurate localized pharmacy count label (Arabic singular/dual/plural & English).
  String localizedPharmaciesLabel(bool isArabic) {
    if (pharmaciesCount <= 0) {
      return isArabic ? 'الصيدلية المركزية' : 'Central catalog';
    }
    if (isArabic) {
      if (pharmaciesCount == 1) return 'صيدلية واحدة';
      if (pharmaciesCount == 2) return 'صيدليتان';
      if (pharmaciesCount >= 3 && pharmaciesCount <= 10) {
        return '$pharmaciesCount صيدليات';
      }
      return '$pharmaciesCount صيدلية';
    }
    return pharmaciesCount == 1 ? '1 pharmacy' : '$pharmaciesCount pharmacies';
  }

  /// Matches free-text search against Arabic/English zone names, governorates, and code.
  bool matchesQuery(String rawQuery) {
    final String q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    final List<String?> candidates = <String?>[
      name,
      nameAr,
      nameEn,
      governorate,
      governorateAr,
      governorateEn,
      code,
      slug,
    ];
    return candidates.any(
      (String? field) => field != null && field.toLowerCase().contains(q),
    );
  }
}

/// Response model for `GET /api/v1/zones`.
class ZoneListResponse {
  final bool status;
  final bool multiZoneEnabled;
  final int? defaultZoneId;
  final List<ZoneModel> zones;

  const ZoneListResponse({
    required this.status,
    this.multiZoneEnabled = true,
    this.defaultZoneId,
    this.zones = const <ZoneModel>[],
  });

  factory ZoneListResponse.fromJson(Map<String, dynamic> json) {
    final List<ZoneModel> parsedZones = <ZoneModel>[];
    final dynamic rawList = json['zones'];
    if (rawList is List) {
      for (final dynamic item in rawList) {
        if (item is Map<String, dynamic>) {
          final ZoneModel zone = ZoneModel.fromJson(item);
          if (zone.id > 0) {
            parsedZones.add(zone);
          }
        }
      }
    }
    return ZoneListResponse(
      status: _parseBool(json['status'], fallback: true),
      multiZoneEnabled: _parseBool(json['multi_zone_enabled'], fallback: true),
      defaultZoneId: _parseInt(json['default_zone_id']),
      zones: parsedZones,
    );
  }
}

/// Response model for `POST /api/v1/zones/detect`.
class ZoneDetectResponse {
  final bool status;
  final bool covered;
  final String? matchedBy;
  final ZoneModel? zone;
  final List<ZoneModel> nearestZones;
  final String? errorMessage;

  const ZoneDetectResponse({
    required this.status,
    required this.covered,
    this.matchedBy,
    this.zone,
    this.nearestZones = const <ZoneModel>[],
    this.errorMessage,
  });

  factory ZoneDetectResponse.fromJson(Map<String, dynamic> json) {
    final List<ZoneModel> nearest = <ZoneModel>[];
    final dynamic rawNearest = json['nearest_zones'];
    if (rawNearest is List) {
      for (final dynamic item in rawNearest) {
        if (item is Map<String, dynamic>) {
          final ZoneModel zone = ZoneModel.fromJson(item);
          if (zone.id > 0) {
            nearest.add(zone);
          }
        }
      }
    }

    final ZoneModel? matchedZone = json['zone'] is Map<String, dynamic>
        ? ZoneModel.fromJson(json['zone'] as Map<String, dynamic>)
        : null;

    return ZoneDetectResponse(
      status: _parseBool(json['status'], fallback: true),
      covered: _parseBool(json['covered'], fallback: matchedZone != null),
      matchedBy: _cleanString(json['matched_by']),
      zone: matchedZone,
      nearestZones: nearest,
      errorMessage: _cleanString(json['message']),
    );
  }
}

/// Incompatible cart item entry returned by `POST /api/v1/zones/select`.
class ZoneIncompatibleCartItem {
  final int? id;
  final int? productId;
  final String name;
  final int? sellerId;
  final int? quantity;

  const ZoneIncompatibleCartItem({
    this.id,
    this.productId,
    required this.name,
    this.sellerId,
    this.quantity,
  });

  factory ZoneIncompatibleCartItem.fromDynamic(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      return ZoneIncompatibleCartItem(
        id: _parseInt(raw['id']) ?? _parseInt(raw['cart_id']),
        productId: _parseInt(raw['product_id']),
        name: _cleanString(raw['name']) ??
            _cleanString(raw['product_name']) ??
            _cleanString(raw['title']) ??
            '',
        sellerId: _parseInt(raw['seller_id']),
        quantity: _parseInt(raw['quantity']),
      );
    }
    return ZoneIncompatibleCartItem(name: _cleanString(raw) ?? '');
  }
}

/// Response model for `POST /api/v1/zones/select`.
class ZoneSelectResponse {
  final bool status;
  final ZoneModel? zone;
  final bool cartCompatible;
  final int incompatibleItemsCount;
  final List<ZoneIncompatibleCartItem> incompatibleItems;
  final String? errorMessage;

  const ZoneSelectResponse({
    required this.status,
    this.zone,
    this.cartCompatible = true,
    this.incompatibleItemsCount = 0,
    this.incompatibleItems = const <ZoneIncompatibleCartItem>[],
    this.errorMessage,
  });

  factory ZoneSelectResponse.fromJson(Map<String, dynamic> json) {
    final List<ZoneIncompatibleCartItem> items = <ZoneIncompatibleCartItem>[];
    final dynamic rawItems = json['incompatible_items'];
    if (rawItems is List) {
      for (final dynamic entry in rawItems) {
        items.add(ZoneIncompatibleCartItem.fromDynamic(entry));
      }
    }

    final int count =
        _parseInt(json['incompatible_items_count']) ?? items.length;
    final bool compatible = _parseBool(
      json['cart_compatible'],
      fallback: count == 0,
    );

    return ZoneSelectResponse(
      status: _parseBool(json['status'], fallback: true),
      zone: json['zone'] is Map<String, dynamic>
          ? ZoneModel.fromJson(json['zone'] as Map<String, dynamic>)
          : null,
      cartCompatible: compatible,
      incompatibleItemsCount: count,
      incompatibleItems: items,
      errorMessage: _cleanString(json['message']),
    );
  }
}
