import 'package:dio/dio.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/repositories/partner_pharmacy_repository_interface.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

class PartnerPharmacyRepository implements PartnerPharmacyRepositoryInterface {
  final DioClient dioClient;

  PartnerPharmacyRepository({required this.dioClient});

  @override
  Future<ApiResponseModel> getPharmacies({
    bool matchCart = false,
    String? guestId,
  }) async {
    try {
      final String uri = matchCart
          ? AppConstants.matchCartPharmaciesUri
          : AppConstants.pharmaciesUri;
      final String? cleanGuestId =
          (guestId != null && guestId.trim().isNotEmpty)
              ? guestId.trim()
              : null;

      final Response<dynamic> response = await dioClient.get(
        uri,
        queryParameters: cleanGuestId != null
            ? <String, dynamic>{'guest_id': cleanGuestId}
            : null,
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(
        ApiErrorHandler.getMessage(e),
        responseValue: e is DioException ? e.response : null,
      );
    }
  }
}
