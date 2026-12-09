import 'dart:async';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/order/domain/repositories/order_repository_interface.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';

class OrderRepository implements OrderRepositoryInterface {
  final DioClient? dioClient;
  OrderRepository({required this.dioClient});

  String _guestQuerySuffix() {
    final ctx = Get.context;
    if (ctx == null) return '';
    try {
      final auth = Provider.of<AuthController>(ctx, listen: false);
      if (auth.isLoggedIn()) return '';
      final guestId = auth.getGuestToken();
      return (guestId != null && guestId.isNotEmpty)
          ? '&guest_id=$guestId'
          : '';
    } catch (_) {
      return '';
    }
  }

  @override
  Future<ApiResponseModel> getOrderList(int offset, String status,
      {String? type}) async {
    try {
      final response = await dioClient!
          .get('${AppConstants.orderUri}$offset&status=$status&type=$type');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getTrackingInfo(String orderID) async {
    try {
      final response = await dioClient!
          .get('${AppConstants.trackingUri}$orderID${_guestQuerySuffix()}');
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> cancelOrder(int? orderId) async {
    try {
      final response = await dioClient!.get(
          '${AppConstants.cancelOrderUri}?order_id=$orderId${_guestQuerySuffix()}');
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
  Future get(String id) {
    throw UnimplementedError();
  }
}
