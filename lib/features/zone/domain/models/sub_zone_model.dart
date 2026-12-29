import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';

String? _cleanSubZoneStr(dynamic value) {
  if (value == null) return null;
  final String trimmed = value.toString().trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
    return null;
  }
  return trimmed;
}

int? _parseSubZoneInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

double? _parseSubZoneDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

bool _parseSubZoneBool(dynamic value, {bool fallback = false}) {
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

/// Sub-zone model matching `GET /api/v1/zones/{id}/sub-zones`.
class SubZoneModel {
  final int id;
  final int zoneId;
  final String name;
  final String? nameAr;
  final String? nameEn;
  final String? slug;
  final bool isHub;
  final double? centerLat;
  final double? centerLng;
  final double? deliveryFeeLocal;
  final double? deliveryFeeNeighbor;
  final double? deliveryFeeHub;
  final double? freeDeliveryMinOrder;
  final bool isActive;

  const SubZoneModel({
    required this.id,
    required this.zoneId,
    required this.name,
    this.nameAr,
    this.nameEn,
    this.slug,
    this.isHub = false,
    this.centerLat,
    this.centerLng,
    this.deliveryFeeLocal,
    this.deliveryFeeNeighbor,
    this.deliveryFeeHub,
    this.freeDeliveryMinOrder,
    this.isActive = true,
  });

  factory SubZoneModel.fromJson(Map<String, dynamic> json) {
    return SubZoneModel(
      id: _parseSubZoneInt(json['id']) ?? 0,
      zoneId: _parseSubZoneInt(json['zone_id']) ?? 0,
      name: _cleanSubZoneStr(json['name']) ??
          _cleanSubZoneStr(json['name_ar']) ??
          _cleanSubZoneStr(json['name_en']) ??
          '',
      nameAr: _cleanSubZoneStr(json['name_ar']),
      nameEn: _cleanSubZoneStr(json['name_en']),
      slug: _cleanSubZoneStr(json['slug']),
      isHub: _parseSubZoneBool(json['is_hub']),
      centerLat: _parseSubZoneDouble(json['center_lat']),
      centerLng: _parseSubZoneDouble(json['center_lng']),
      deliveryFeeLocal: _parseSubZoneDouble(json['delivery_fee_local']),
      deliveryFeeNeighbor: _parseSubZoneDouble(json['delivery_fee_neighbor']),
      deliveryFeeHub: _parseSubZoneDouble(json['delivery_fee_hub']),
      freeDeliveryMinOrder:
          _parseSubZoneDouble(json['free_delivery_min_order']),
      isActive: _parseSubZoneBool(json['is_active'], fallback: true),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'zone_id': zoneId,
        'name': name,
        'name_ar': nameAr,
        'name_en': nameEn,
        'slug': slug,
        'is_hub': isHub,
        'center_lat': centerLat,
        'center_lng': centerLng,
        'delivery_fee_local': deliveryFeeLocal,
        'delivery_fee_neighbor': deliveryFeeNeighbor,
        'delivery_fee_hub': deliveryFeeHub,
        'free_delivery_min_order': freeDeliveryMinOrder,
        'is_active': isActive,
      };

  String localizedName(bool isArabic) {
    if (isArabic) {
      return _cleanSubZoneStr(nameAr) ??
          _cleanSubZoneStr(name) ??
          _cleanSubZoneStr(nameEn) ??
          '';
    }
    return _cleanSubZoneStr(nameEn) ??
        _cleanSubZoneStr(name) ??
        _cleanSubZoneStr(nameAr) ??
        '';
  }
}

/// Response model for `GET /api/v1/zones/{id}/sub-zones`.
class ZoneSubZonesResponse {
  final bool status;
  final ZoneModel? zone;
  final List<SubZoneModel> subZones;

  const ZoneSubZonesResponse({
    required this.status,
    this.zone,
    this.subZones = const <SubZoneModel>[],
  });

  factory ZoneSubZonesResponse.fromJson(Map<String, dynamic> json) {
    final List<SubZoneModel> parsed = <SubZoneModel>[];
    final dynamic rawList = json['sub_zones'];
    if (rawList is List) {
      for (final dynamic item in rawList) {
        if (item is Map) {
          final Map<String, dynamic> map = item.map(
            (dynamic k, dynamic v) =>
                MapEntry<String, dynamic>(k.toString(), v),
          );
          final SubZoneModel subZone = SubZoneModel.fromJson(map);
          if (subZone.id > 0) {
            parsed.add(subZone);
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

    return ZoneSubZonesResponse(
      status: _parseSubZoneBool(json['status'], fallback: true),
      zone: parsedZone,
      subZones: parsed,
    );
  }
}
