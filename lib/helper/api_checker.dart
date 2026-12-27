import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/data/model/error_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:provider/provider.dart';

class ApiChecker {
  static bool _isClearingAuth = false;

  static void checkApi(ApiResponseModel apiResponse,
      {bool firebaseResponse = false}) {
    final context = Get.context;
    if (context == null) return;

    dynamic errorResponse;
    if (apiResponse.error is String) {
      errorResponse = apiResponse.error;
    } else if (apiResponse.error is ErrorResponse) {
      errorResponse = apiResponse.error;
    } else if (apiResponse.error is Map<String, dynamic>) {
      errorResponse = ErrorResponse.fromJson(apiResponse.error);
    } else {
      errorResponse = apiResponse.error?.toString() ?? '';
    }

    final String normalizedErr =
        errorResponse is String ? errorResponse.trim().toLowerCase() : '';
    final bool is401 = apiResponse.response?.statusCode == 401 ||
        apiResponse.error == "Failed to load data - status code: 401" ||
        normalizedErr == 'unauthorized' ||
        normalizedErr == 'unauthenticated.';

    if (is401) {
      if (!_isClearingAuth) {
        _isClearingAuth = true;
        try {
          final AuthController auth =
              Provider.of<AuthController>(context, listen: false);
          if (auth.isLoggedIn() || auth.getUserToken().isNotEmpty) {
            try {
              Provider.of<PatientProfileController>(context, listen: false)
                  .clear();
            } catch (_) {}
            auth.clearSharedData().whenComplete(() {
              _isClearingAuth = false;
            });
          } else {
            _isClearingAuth = false;
          }
        } catch (_) {
          _isClearingAuth = false;
        }
      }
    } else if (apiResponse.response?.statusCode == 500) {
      showCustomSnackBar(
          getTranslated('internal_server_error', context), context);
    } else if (apiResponse.response?.statusCode == 503) {
      final dynamic data = apiResponse.response?.data;
      final String msg =
          data is Map ? (data['message']?.toString() ?? '') : '';
      if (msg.isNotEmpty) {
        showCustomSnackBar(msg, context);
      }
    } else {
      String? errorMessage;
      if (errorResponse is String) {
        errorMessage = firebaseResponse
            ? errorResponse.replaceAll('_', ' ')
            : errorResponse;
      } else if (errorResponse is ErrorResponse &&
          errorResponse.errors?.isNotEmpty == true) {
        errorMessage = errorResponse.errors![0].message;
      } else {
        errorMessage = apiResponse.error?.toString();
      }
      if (errorMessage != null && errorMessage.trim().isNotEmpty) {
        showCustomSnackBar(errorMessage, context);
      }
    }
  }

  static ErrorResponse getError(ApiResponseModel apiResponse) {
    ErrorResponse error;

    try {
      if (apiResponse.response?.data is Map<String, dynamic>) {
        error = ErrorResponse.fromJson(apiResponse.response!.data);
      } else {
        throw const FormatException('Not a map');
      }
    } catch (_) {
      if (apiResponse.error is ErrorResponse) {
        error = apiResponse.error as ErrorResponse;
      } else if (apiResponse.error is Map<String, dynamic>) {
        error = ErrorResponse.fromJson(apiResponse.error);
      } else {
        error = ErrorResponse(errors: [
          Errors(code: '', message: apiResponse.error?.toString() ?? '')
        ]);
      }
    }
    return error;
  }
}
