import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:path/path.dart' as p;

class PrescriptionRepository {
  final DioClient? dioClient;
  PrescriptionRepository({required this.dioClient});

  Map<String, dynamic>? _zoneHeaders() {
    final String? activeZone = dioClient?.currentZoneId;
    if (activeZone == null) return null;
    return <String, dynamic>{AppConstants.zoneHeaderKey: activeZone};
  }

  Future<ApiResponseModel> getList(int offset) async {
    try {
      final response = await dioClient!.get(
        '${AppConstants.prescriptionUri}?limit=10&offset=$offset',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  static MediaType _imageMediaType(String filePath) {
    final String ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');
    switch (ext) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      case 'gif':
        return MediaType('image', 'gif');
      case 'heic':
      case 'heif':
        return MediaType('image', 'heic');
      default:
        return MediaType('image', 'jpeg');
    }
  }

  /// Uploads prescription images through [DioClient] so auth (`Authorization`
  /// only when non-empty), `Accept: application/json`, `lang`, `X-Zone-Id`,
  /// streaming file reads, and 60s timeouts are always enforced.
  Future<ApiResponseModel> create(List<XFile> images, String notes) async {
    try {
      final List<MultipartFile> files = <MultipartFile>[];
      for (final XFile image in images) {
        final String fileName = p.basename(image.path);
        final MediaType contentType = _imageMediaType(image.path);
        if (kIsWeb) {
          final Uint8List bytes = await image.readAsBytes();
          files.add(
            MultipartFile.fromBytes(
              bytes,
              filename: fileName,
              contentType: contentType,
            ),
          );
        } else {
          files.add(
            await MultipartFile.fromFile(
              image.path,
              filename: fileName,
              contentType: contentType,
            ),
          );
        }
      }

      final FormData formData = FormData.fromMap(<String, dynamic>{
        'images[]': files,
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      });

      final Response response = await dioClient!.post(
        AppConstants.prescriptionUri,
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

  Future<ApiResponseModel> delete(int id) async {
    try {
      final response = await dioClient!.delete(
        '${AppConstants.prescriptionUri}/$id',
        options: Options(headers: _zoneHeaders()),
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }
}
