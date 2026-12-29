import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/repositories/zone_repository_interface.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/services/zone_service_interface.dart';

class ZoneService implements ZoneServiceInterface {
  final ZoneRepositoryInterface zoneRepositoryInterface;

  ZoneService({required this.zoneRepositoryInterface});

  @override
  Future<ApiResponseModel> getZones() => zoneRepositoryInterface.getZones();

  @override
  Future<ApiResponseModel> getZoneDetails(int zoneId) =>
      zoneRepositoryInterface.getZoneDetails(zoneId);

  @override
  Future<ApiResponseModel> getZoneSubZones(int zoneId) =>
      zoneRepositoryInterface.getZoneSubZones(zoneId);

  @override
  Future<ApiResponseModel> detectZone({
    double? lat,
    double? lng,
    String? governorate,
    String? city,
    String? zip,
  }) =>
      zoneRepositoryInterface.detectZone(
        lat: lat,
        lng: lng,
        governorate: governorate,
        city: city,
        zip: zip,
      );

  @override
  Future<ApiResponseModel> selectZone({
    required int zoneId,
    String? guestId,
  }) =>
      zoneRepositoryInterface.selectZone(
        zoneId: zoneId,
        guestId: guestId,
      );

  @override
  Future<ApiResponseModel> clearCart({String? guestId}) =>
      zoneRepositoryInterface.clearCart(guestId: guestId);
}
