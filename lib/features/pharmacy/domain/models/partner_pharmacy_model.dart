import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';

String? _cleanStr(dynamic value) {
  if (value == null) return null;
  final String trimmed = value.toString().trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
    return null;
  }
  return trimmed;
}

String? _extractImageUrl(dynamic primary, dynamic fallbackObj) {
  if (primary is String) {
    final String? clean = _cleanStr(primary);
    if (clean != null) return clean;
  } else if (primary is Map) {
    final String? path = _cleanStr(primary['path']) ?? _cleanStr(primary['url']);
    if (path != null) return path;
  }
  if (fallbackObj is Map) {
    return _cleanStr(fallbackObj['path']) ?? _cleanStr(fallbackObj['url']);
  }
  if (fallbackObj is String) {
    return _cleanStr(fallbackObj);
  }
  return null;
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

/// Missing or under-stocked cart item reported by `/api/v1/pharmacies/match-cart`
/// or by HTTP 422 `pharmacy_items_unavailable` on order placement.
class PharmacyMissingItem {
  final int productId;
  final String name;
  final int requestedQty;
  final int availableStock;

  const PharmacyMissingItem({
    this.productId = 0,
    required this.name,
    this.requestedQty = 1,
    this.availableStock = 0,
  });

  factory PharmacyMissingItem.fromDynamic(dynamic raw) {
    if (raw is Map) {
      final Map<String, dynamic> map = raw.map(
        (dynamic key, dynamic value) => MapEntry<String, dynamic>(key.toString(), value),
      );
      return PharmacyMissingItem(
        productId: _parseInt(map['product_id']) ?? _parseInt(map['id']) ?? 0,
        name: _cleanStr(map['name']) ??
            _cleanStr(map['product_name']) ??
            _cleanStr(map['title']) ??
            '',
        requestedQty:
            _parseInt(map['requested_qty']) ?? _parseInt(map['quantity']) ?? 1,
        availableStock:
            _parseInt(map['available_stock']) ?? _parseInt(map['stock']) ?? 0,
      );
    }
    return PharmacyMissingItem(name: _cleanStr(raw) ?? '');
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'product_id': productId,
        'name': name,
        'requested_qty': requestedQty,
        'available_stock': availableStock,
      };
}

/// Partner pharmacy model matching `/api/v1/pharmacies` and `/api/v1/pharmacies/match-cart`.
class PartnerPharmacyModel {
  final int id;
  final int? shopId;
  final int? zoneId;
  final int? subZoneId;
  final String? subZoneName;
  final String name;
  final String? address;
  final String? phone;
  final String? image;
  final String? banner;
  final String? slug;
  final String inventoryMode;
  final bool temporaryClose;
  final bool vacationStatus;
  final bool matchesAll;
  final int availableItemsCount;
  final int totalItemsCount;
  final int missingItemsCount;
  final List<PharmacyMissingItem> missingItems;
  final double? estimatedCartSubtotal;
  final bool hasCustomPrices;
  final bool hasPrescriptionItems;
  final bool hasColdChainItems;
  final String? deliveryTier;
  final double? deliveryDistanceKm;
  final double? baseDeliveryFee;
  final double? deliveryFee;
  final double? deliveryFeeDelta;
  final double? deliverySubsidy;
  final bool freeDeliveryApplied;
  final double? freeDeliveryMinOrder;
  final String? estimatedMinutes;

  const PartnerPharmacyModel({
    required this.id,
    this.shopId,
    this.zoneId,
    this.subZoneId,
    this.subZoneName,
    required this.name,
    this.address,
    this.phone,
    this.image,
    this.banner,
    this.slug,
    this.inventoryMode = 'opt_out',
    this.temporaryClose = false,
    this.vacationStatus = false,
    this.matchesAll = true,
    this.availableItemsCount = 0,
    this.totalItemsCount = 0,
    this.missingItemsCount = 0,
    this.missingItems = const <PharmacyMissingItem>[],
    this.estimatedCartSubtotal,
    this.hasCustomPrices = false,
    this.hasPrescriptionItems = false,
    this.hasColdChainItems = false,
    this.deliveryTier,
    this.deliveryDistanceKm,
    this.baseDeliveryFee,
    this.deliveryFee,
    this.deliveryFeeDelta,
    this.deliverySubsidy,
    this.freeDeliveryApplied = false,
    this.freeDeliveryMinOrder,
    this.estimatedMinutes,
  });

  bool get isClosed => temporaryClose || vacationStatus;

  /// True when backend ran cart matching and returned item counts.
  bool get hasCartMatchData => totalItemsCount > 0;

  /// True when this pharmacy fulfills every item currently in the cart.
  bool get hasAllCartItems => matchesAll && totalItemsCount > 0;

  /// True when this pharmacy is missing one or more cart items.
  bool get hasMissingItems => !matchesAll;

  int get effectiveMissingCount =>
      missingItemsCount > 0 ? missingItemsCount : missingItems.length;

  bool get isOptIn => inventoryMode == 'opt_in';
  bool get isOptOut => inventoryMode == 'opt_out';

  bool get isFreeLocalDelivery =>
      freeDeliveryApplied && (deliveryFee != null && deliveryFee == 0);

  bool get hasDeliveryPricingInfo =>
      deliveryFee != null || freeDeliveryApplied || estimatedMinutes != null;

  factory PartnerPharmacyModel.fromJson(Map<String, dynamic> json) {
    final List<PharmacyMissingItem> parsedMissing = <PharmacyMissingItem>[];
    final dynamic rawMissing = json['missing_items'];
    if (rawMissing is List) {
      for (final dynamic entry in rawMissing) {
        final PharmacyMissingItem item = PharmacyMissingItem.fromDynamic(entry);
        if (item.name.isNotEmpty || item.productId > 0) {
          parsedMissing.add(item);
        }
      }
    }

    final int parsedMissingCount =
        _parseInt(json['missing_items_count']) ?? parsedMissing.length;
    final int parsedTotalCount = _parseInt(json['total_items_count']) ?? 0;
    final int parsedAvailableCount = _parseInt(json['available_items_count']) ??
        (parsedTotalCount > 0
            ? (parsedTotalCount - parsedMissingCount).clamp(0, parsedTotalCount)
            : 0);

    final bool parsedMatchesAll = _parseBool(
      json['matches_all'],
      fallback: parsedMissingCount == 0 && parsedMissing.isEmpty,
    );

    return PartnerPharmacyModel(
      id: _parseInt(json['id']) ?? _parseInt(json['seller_id']) ?? 0,
      shopId: _parseInt(json['shop_id']),
      zoneId: _parseInt(json['zone_id']),
      subZoneId: _parseInt(json['sub_zone_id']),
      subZoneName: _cleanStr(json['sub_zone_name']),
      name: _cleanStr(json['name']) ?? '',
      address: _cleanStr(json['address']),
      phone: _cleanStr(json['phone']) ?? _cleanStr(json['contact']),
      image: _extractImageUrl(json['image'], json['image_full_url']),
      banner: _extractImageUrl(json['banner'], json['banner_full_url']),
      slug: _cleanStr(json['slug']),
      inventoryMode: _cleanStr(json['inventory_mode']) ?? 'opt_out',
      temporaryClose: _parseBool(json['temporary_close']),
      vacationStatus: _parseBool(json['vacation_status']),
      matchesAll: parsedMatchesAll,
      availableItemsCount: parsedAvailableCount,
      totalItemsCount: parsedTotalCount,
      missingItemsCount: parsedMissingCount,
      missingItems: parsedMissing,
      estimatedCartSubtotal: _parseDouble(json['estimated_cart_subtotal']),
      hasCustomPrices: _parseBool(json['has_custom_prices']),
      hasPrescriptionItems: _parseBool(json['has_prescription_items']),
      hasColdChainItems: _parseBool(json['has_cold_chain_items']),
      deliveryTier: _cleanStr(json['delivery_tier']),
      deliveryDistanceKm: _parseDouble(json['delivery_distance_km']),
      baseDeliveryFee: _parseDouble(json['base_delivery_fee']),
      deliveryFee: _parseDouble(json['delivery_fee']),
      deliveryFeeDelta: _parseDouble(json['delivery_fee_delta']),
      deliverySubsidy: _parseDouble(json['delivery_subsidy']),
      freeDeliveryApplied: _parseBool(json['free_delivery_applied']),
      freeDeliveryMinOrder: _parseDouble(json['free_delivery_min_order']),
      estimatedMinutes: _cleanStr(json['estimated_minutes']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'shop_id': shopId,
        'zone_id': zoneId,
        'sub_zone_id': subZoneId,
        'sub_zone_name': subZoneName,
        'name': name,
        'address': address,
        'phone': phone,
        'image': image,
        if (banner != null) 'banner': banner,
        'slug': slug,
        'inventory_mode': inventoryMode,
        'temporary_close': temporaryClose,
        'vacation_status': vacationStatus,
        'matches_all': matchesAll,
        'available_items_count': availableItemsCount,
        'total_items_count': totalItemsCount,
        'missing_items_count': missingItemsCount,
        'missing_items':
            missingItems.map((PharmacyMissingItem e) => e.toJson()).toList(),
        'estimated_cart_subtotal': estimatedCartSubtotal,
        'has_custom_prices': hasCustomPrices,
        'has_prescription_items': hasPrescriptionItems,
        'has_cold_chain_items': hasColdChainItems,
        'delivery_tier': deliveryTier,
        'delivery_distance_km': deliveryDistanceKm,
        'base_delivery_fee': baseDeliveryFee,
        'delivery_fee': deliveryFee,
        'delivery_fee_delta': deliveryFeeDelta,
        'delivery_subsidy': deliverySubsidy,
        'free_delivery_applied': freeDeliveryApplied,
        'free_delivery_min_order': freeDeliveryMinOrder,
        'estimated_minutes': estimatedMinutes,
      };
}

/// Response wrapper for `GET /api/v1/pharmacies` and `GET /api/v1/pharmacies/match-cart`.
class PartnerPharmacyResponse {
  final bool status;
  final ZoneModel? zone;
  final bool cartMatched;
  final List<PartnerPharmacyModel> pharmacies;

  const PartnerPharmacyResponse({
    required this.status,
    this.zone,
    this.cartMatched = false,
    this.pharmacies = const <PartnerPharmacyModel>[],
  });

  factory PartnerPharmacyResponse.fromJson(Map<String, dynamic> json) {
    final List<PartnerPharmacyModel> parsed = <PartnerPharmacyModel>[];
    final dynamic rawList = json['pharmacies'];
    if (rawList is List) {
      for (final dynamic item in rawList) {
        if (item is Map) {
          final Map<String, dynamic> map = item.map(
            (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
          );
          final PartnerPharmacyModel pharmacy =
              PartnerPharmacyModel.fromJson(map);
          if (pharmacy.id > 0) {
            parsed.add(pharmacy);
          }
        }
      }
    }

    ZoneModel? parsedZone;
    final dynamic rawZone = json['zone'];
    if (rawZone is Map) {
      parsedZone = ZoneModel.fromJson(
        rawZone.map(
          (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
        ),
      );
    }

    return PartnerPharmacyResponse(
      status: _parseBool(json['status'], fallback: true),
      zone: parsedZone,
      cartMatched: _parseBool(json['cart_matched']),
      pharmacies: parsed,
    );
  }
}

/// Structured HTTP 422 payload returned when placing an order with a `pharmacy_id`
/// that is missing one or more items from the cart.
class PharmacyUnavailableError {
  static const String errorCode = 'pharmacy_items_unavailable';

  final String code;
  final String message;
  final List<PharmacyMissingItem> missingItems;

  const PharmacyUnavailableError({
    required this.code,
    required this.message,
    this.missingItems = const <PharmacyMissingItem>[],
  });

  /// Returns a [PharmacyUnavailableError] if [apiResponse] represents an HTTP 422
  /// `pharmacy_items_unavailable` response; otherwise returns `null`.
  static PharmacyUnavailableError? fromApiResponse(ApiResponseModel apiResponse) {
    final dynamic response = apiResponse.response;
    if (response == null) return null;
    final int? statusCode = response.statusCode is int ? response.statusCode as int : null;
    if (statusCode != 422) return null;

    final dynamic rawData = response.data;
    if (rawData is! Map) return null;
    final Map<String, dynamic> data = rawData.map(
      (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
    );

    final String? code = _cleanStr(data['code']);
    if (code != errorCode) return null;

    final List<PharmacyMissingItem> items = <PharmacyMissingItem>[];
    if (data['missing_items'] is List) {
      for (final dynamic entry in data['missing_items'] as List) {
        final PharmacyMissingItem item = PharmacyMissingItem.fromDynamic(entry);
        if (item.name.isNotEmpty || item.productId > 0) {
          items.add(item);
        }
      }
    }

    return PharmacyUnavailableError(
      code: code!,
      message: _cleanStr(data['message']) ?? '',
      missingItems: items,
    );
  }

  String formattedMessage(String fallbackPrefix) {
    final String base = message.isNotEmpty ? message : fallbackPrefix;
    final List<String> names = missingItems
        .map((PharmacyMissingItem e) => e.name.trim())
        .where((String n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return base;
    final String joined = names.join(', ');
    if (base.contains(names.first)) return base;
    return '$base: $joined';
  }
}
