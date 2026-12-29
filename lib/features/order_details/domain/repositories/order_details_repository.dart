import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/order_details/domain/repositories/order_details_repository_interface.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';

class OrderDetailsRepository implements OrderDetailsRepositoryInterface {
  final DioClient? dioClient;
  OrderDetailsRepository({required this.dioClient});

  String? _resolveGuestId({bool onlyWhenGuest = true}) {
    final ctx = Get.context;
    if (ctx == null) return null;
    try {
      final auth = Provider.of<AuthController>(ctx, listen: false);
      if (onlyWhenGuest && auth.isLoggedIn()) return null;
      final guestId = auth.getGuestToken();
      return (guestId != null && guestId.isNotEmpty) ? guestId : null;
    } catch (_) {
      return null;
    }
  }

  String _guestQuerySuffix() {
    final guestId = _resolveGuestId(onlyWhenGuest: true);
    return guestId != null ? '&guest_id=$guestId' : '';
  }

  @override
  Future<ApiResponseModel> get(String orderID) async {
    try {
      final response = await dioClient!
          .get('${AppConstants.orderDetailsUri}$orderID${_guestQuerySuffix()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getOrderFromOrderId(String orderID) async {
    try {
      final guestId = _resolveGuestId(onlyWhenGuest: false) ?? '1';
      final response = await dioClient!
          .get('${AppConstants.getOrderFromOrderId}$orderID&guest_id=$guestId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> downloadDigitalProduct(int orderDetailsId) async {
    try {
      final guestId = _resolveGuestId(onlyWhenGuest: false) ?? '1';
      final response = await dioClient!.get(
          '${AppConstants.downloadDigitalProduct}$orderDetailsId?guest_id=$guestId');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> resendOtpForDigitalProduct(int orderId) async {
    try {
      final response = await dioClient!.post(
          AppConstants.otpVResendForDigitalProduct,
          data: {'order_details_id': orderId});
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> otpVerificationForDigitalProduct(
      int orderId, String otp) async {
    try {
      final guestId = _resolveGuestId(onlyWhenGuest: false) ?? '1';
      final response = await dioClient!.get(
        '${AppConstants.otpVerificationForDigitalProduct}?order_details_id=$orderId&otp=$otp&guest_id=$guestId',
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> trackYourOrder(
      String orderId, String phoneNumber) async {
    try {
      final String? guestId = _resolveGuestId(onlyWhenGuest: false);
      final response = await dioClient!.post(AppConstants.orderTrack, data: {
        'order_id': orderId,
        'phone_number': phoneNumber.trim(),
        if (guestId != null && guestId.isNotEmpty) 'guest_id': guestId,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<ApiResponseModel> reorder(String orderId) async {
    try {
      final response = await dioClient!.post(AppConstants.reorder, data: {
        'order_id': orderId,
      });
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    throw UnimplementedError();
  }

  @override
  Future getOrderInvoice(String orderID) async {
    try {
      final response = await dioClient!.get(
        '${AppConstants.generateInvoice}$orderID${_guestQuerySuffix()}',
        options: Options(responseType: ResponseType.bytes),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> submitOrderApproval(
      String orderId, String decision) async {
    try {
      final Response<dynamic> response = await dioClient!.post(
        AppConstants.orderApprovalUri(orderId),
        data: <String, dynamic>{'decision': decision},
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(
        ApiErrorHandler.getMessage(e),
        responseValue: e is DioException ? e.response : null,
      );
    }
  }

  @override
  Future<HttpClientResponse> productDownload(String? url) async {
    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(url!));
      final HttpClientResponse response = await request.close();
      client.close();
      return response;
    } catch (_) {
      client.close(force: true);
      rethrow;
    }
  }
}
