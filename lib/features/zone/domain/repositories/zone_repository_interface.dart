import 'package:kk_thotix_m3aak/data/model/api_response.dart';

abstract class ZoneRepositoryInterface {
  Future<ApiResponseModel> getZones();

  Future<ApiResponseModel> getZoneDetails(int zoneId);

  Future<ApiResponseModel> getZoneSubZones(int zoneId);

  Future<ApiResponseModel> detectZone({
    double? lat,
    double? lng,
    String? governorate,
    String? city,
    String? zip,
  });

  Future<ApiResponseModel> selectZone({
    required int zoneId,
    String? guestId,
  });

  Future<ApiResponseModel> clearCart({String? guestId});
}
