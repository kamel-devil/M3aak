import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/repositories/patient_profile_repository_interface.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:path/path.dart' as p;

class PatientProfileRepository implements PatientProfileRepositoryInterface {
  final DioClient? dioClient;

  PatientProfileRepository({required this.dioClient});

  Map<String, dynamic>? _zoneHeaders() {
    final String? activeZone = dioClient?.currentZoneId;
    if (activeZone == null) return null;
    return <String, dynamic>{AppConstants.zoneHeaderKey: activeZone};
  }

  static MediaType _mediaTypeFor(String extensionOrPath) {
    final String ext = extensionOrPath.contains('.')
        ? p.extension(extensionOrPath).toLowerCase().replaceFirst('.', '')
        : extensionOrPath.toLowerCase().replaceFirst('.', '');
    switch (ext) {
      case 'pdf':
        return MediaType('application', 'pdf');
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'jpg':
      case 'jpeg':
      default:
        return MediaType('image', 'jpeg');
    }
  }

  @override
  Future<ApiResponseModel> getProfiles() async {
    try {
      final Response response = await dioClient!.get(
        AppConstants.patientProfilesUri,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> createProfile(Map<String, dynamic> body) async {
    try {
      final Response response = await dioClient!.post(
        AppConstants.patientProfilesUri,
        data: body,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getProfileDetail(int profileId) async {
    try {
      final Response response = await dioClient!.get(
        '${AppConstants.patientProfilesUri}/$profileId',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> updateProfile(
    int profileId,
    Map<String, dynamic> body,
  ) async {
    try {
      final Response response = await dioClient!.put(
        '${AppConstants.patientProfilesUri}/$profileId',
        data: body,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> deleteProfile(int profileId) async {
    try {
      final Response response = await dioClient!.delete(
        '${AppConstants.patientProfilesUri}/$profileId',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> syncOrders(int profileId) async {
    try {
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/sync-orders',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> searchMedicines(String query) async {
    try {
      final Response response = await dioClient!.get(
        '${AppConstants.patientProfilesUri}/medicine-search',
        queryParameters: <String, dynamic>{'q': query},
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> addMedication(
    int profileId,
    Map<String, dynamic> body,
  ) async {
    try {
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/medications',
        data: body,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> updateMedication(
    int profileId,
    int medicationId,
    Map<String, dynamic> body,
  ) async {
    try {
      final Response response = await dioClient!.put(
        '${AppConstants.patientProfilesUri}/$profileId/medications/$medicationId',
        data: body,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> deleteMedication(
    int profileId,
    int medicationId,
  ) async {
    try {
      final Response response = await dioClient!.delete(
        '${AppConstants.patientProfilesUri}/$profileId/medications/$medicationId',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> uploadDocument({
    required int profileId,
    required String title,
    required String documentType,
    String? doctorName,
    String? facilityName,
    String? documentDate,
    String? notes,
    required List<PatientUploadFile> files,
  }) async {
    try {
      final List<MultipartFile> multipartFiles = <MultipartFile>[];
      for (final PatientUploadFile file in files) {
        final MediaType contentType = _mediaTypeFor(
          file.extension.isNotEmpty ? file.extension : file.name,
        );
        if (kIsWeb || file.path == null || file.path!.isEmpty) {
          if (file.bytes == null) continue;
          multipartFiles.add(
            MultipartFile.fromBytes(
              file.bytes!,
              filename: file.name,
              contentType: contentType,
            ),
          );
        } else {
          multipartFiles.add(
            await MultipartFile.fromFile(
              file.path!,
              filename: file.name,
              contentType: contentType,
            ),
          );
        }
      }

      final FormData formData = FormData.fromMap(<String, dynamic>{
        'title': title.trim(),
        'document_type': documentType,
        if (doctorName != null && doctorName.trim().isNotEmpty)
          'doctor_name': doctorName.trim(),
        if (facilityName != null && facilityName.trim().isNotEmpty)
          'facility_name': facilityName.trim(),
        if (documentDate != null && documentDate.trim().isNotEmpty)
          'document_date': documentDate.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'files[]': multipartFiles,
      });

      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/documents',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          headers: _zoneHeaders(),
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> deleteDocument(int profileId, int documentId) async {
    try {
      final Response response = await dioClient!.delete(
        '${AppConstants.patientProfilesUri}/$profileId/documents/$documentId',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> createSharePass(
    int profileId,
    Map<String, dynamic> body,
  ) async {
    try {
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/share',
        data: body,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> revokeSharePass(int profileId, int tokenId) async {
    try {
      final Response response = await dioClient!.delete(
        '${AppConstants.patientProfilesUri}/$profileId/share/$tokenId',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getAccessLogs(int profileId) async {
    try {
      final Response response = await dioClient!.get(
        '${AppConstants.patientProfilesUri}/$profileId/access-logs',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> exportPdf(
    int profileId, {
    required String lang,
  }) async {
    try {
      final Response response = await dioClient!.get(
        '${AppConstants.patientProfilesUri}/$profileId/export-pdf',
        queryParameters: <String, dynamic>{'lang': lang},
        options: Options(
          responseType: ResponseType.bytes,
          headers: <String, dynamic>{
            ...?_zoneHeaders(),
            'Accept': 'application/pdf',
          },
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> getChronicAlerts() async {
    try {
      final Response response = await dioClient!.get(
        '${AppConstants.patientProfilesUri}/alerts',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> markMedicationRefilled(
    int profileId,
    int medicationId, {
    String? refilledDate,
  }) async {
    try {
      final Map<String, dynamic> body = <String, dynamic>{
        if (refilledDate != null && refilledDate.trim().isNotEmpty)
          'refilled_date': refilledDate.trim(),
      };
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/medications/$medicationId/mark-refilled',
        data: body.isNotEmpty ? body : null,
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> snoozeMedicationAlert(
    int profileId,
    int medicationId,
    int days,
  ) async {
    try {
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/medications/$medicationId/snooze',
        data: <String, dynamic>{'days': days},
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  @override
  Future<ApiResponseModel> dismissMedicationAlert(
    int profileId,
    int medicationId,
  ) async {
    try {
      final Response response = await dioClient!.post(
        '${AppConstants.patientProfilesUri}/$profileId/medications/$medicationId/dismiss-alert',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }
}
