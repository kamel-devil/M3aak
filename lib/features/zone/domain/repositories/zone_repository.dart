import 'package:dio/dio.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/repositories/zone_repository_interface.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

class ZoneRepository implements ZoneRepositoryInterface {
  final DioClient dioClient;

  ZoneRepository({required this.dioClient});

  @override
  Future<ApiResponseModel> getZones() async {
    try {
      final Response<dynamic> response =
          await dioClient.get(AppConstants.zonesUri);
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getZoneDetails(int zoneId) async {
    try {
      final Response<dynamic> response =
          await dioClient.get('${AppConstants.zonesUri}/$zoneId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getZoneSubZones(int zoneId) async {
    try {
      final Response<dynamic> response =
          await dioClient.get(AppConstants.zoneSubZonesUri(zoneId));
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(
        ApiErrorHandler.getMessage(e),
        responseValue: e is DioException ? e.response : null,
      );
    }
  }

  @override
  Future<ApiResponseModel> detectZone({
    double? lat,
    double? lng,
    String? governorate,
    String? city,
    String? zip,
  }) async {
    try {
      final Map<String, dynamic> body = <String, dynamic>{
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (governorate != null && governorate.trim().isNotEmpty)
          'governorate': governorate.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (zip != null && zip.trim().isNotEmpty) 'zip': zip.trim(),
      };
      final Response<dynamic> response = await dioClient.post(
        AppConstants.zoneDetectUri,
        data: body,
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> selectZone({
    required int zoneId,
    String? guestId,
  }) async {
    try {
      final Map<String, dynamic> body = <String, dynamic>{
        'zone_id': zoneId,
        if (guestId != null && guestId.trim().isNotEmpty)
          'guest_id': guestId.trim(),
      };
      final Response<dynamic> response = await dioClient.post(
        AppConstants.zoneSelectUri,
        data: body,
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> clearCart({String? guestId}) async {
    try {
      final String? cleanGuestId =
          (guestId != null && guestId.trim().isNotEmpty) ? guestId.trim() : null;
      final Response<dynamic> response = await dioClient.delete(
        AppConstants.clearCartUri,
        queryParameters: cleanGuestId != null
            ? <String, dynamic>{'guest_id': cleanGuestId}
            : null,
        data: cleanGuestId != null
            ? <String, dynamic>{'guest_id': cleanGuestId}
            : null,
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }
}
