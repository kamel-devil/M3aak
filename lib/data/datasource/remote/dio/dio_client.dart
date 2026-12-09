import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DioClient {
  final String baseUrl;
  final LoggingInterceptor loggingInterceptor;
  final SharedPreferences sharedPreferences;

  Dio? dio;
  String? token;
  String? countryCode;
  String? zoneId;

  DioClient(
    this.baseUrl,
    Dio? dioC, {
    required this.loggingInterceptor,
    required this.sharedPreferences,
  }) {
    token = sharedPreferences.getString(AppConstants.userLoginToken);
    countryCode = sharedPreferences.getString(AppConstants.countryCode) ??
        AppConstants.languages[0].countryCode;
    zoneId = sharedPreferences.getString(AppConstants.selectedZoneId);
    dio = dioC ?? Dio();
    dio
      ?..options.baseUrl = baseUrl
      ..options.connectTimeout = const Duration(seconds: 15)
      ..options.receiveTimeout = const Duration(seconds: 20)
      ..options.sendTimeout = const Duration(seconds: 20)
      ..options.headers = _buildHeaders(token, countryCode, zoneId);

    if (!kIsWeb && dio?.httpClientAdapter is IOHttpClientAdapter) {
      (dio!.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final HttpClient client = HttpClient();
        client.maxConnectionsPerHost = 12;
        client.idleTimeout = const Duration(seconds: 15);
        return client;
      };
    }

    if (kDebugMode) {
      dio!.interceptors.add(loggingInterceptor);
    }
  }

  String get langCode => _normalizeLang(countryCode);
  String? get currentZoneId => _cleanNonEmpty(zoneId);

  static String _normalizeLang(String? langCountryCode) {
    final String fallback =
        (AppConstants.languages.first.countryCode ?? 'SA').toLowerCase();
    final String raw = (langCountryCode ?? '').trim();
    if (raw.isEmpty) {
      return fallback == 'us' ? 'en' : fallback;
    }
    if (raw.toUpperCase() == 'US' || raw.toLowerCase() == 'en') {
      return 'en';
    }
    return raw.toLowerCase();
  }

  static String? _cleanNonEmpty(String? value) {
    final String trimmed = (value ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  Map<String, dynamic> _buildHeaders(
    String? authToken,
    String? langCountryCode,
    String? activeZoneId,
  ) {
    final Map<String, dynamic> headers = <String, dynamic>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
      AppConstants.langKey: _normalizeLang(langCountryCode),
    };
    final String? cleanToken = _cleanNonEmpty(authToken);
    if (cleanToken != null) {
      headers['Authorization'] = 'Bearer $cleanToken';
    }
    final String? cleanZone = _cleanNonEmpty(activeZoneId);
    if (cleanZone != null) {
      headers[AppConstants.zoneHeaderKey] = cleanZone;
    }
    return headers;
  }

  void updateHeader(String? token, String? countryCode, {String? zoneId}) {
    final String? nextToken = token ?? this.token;
    final String nextCountry = _normalizeLang(countryCode ?? this.countryCode);
    final String? nextZone = zoneId ?? this.zoneId;
    this.token = _cleanNonEmpty(nextToken);
    this.countryCode = nextCountry;
    this.zoneId = _cleanNonEmpty(nextZone);
    dio!.options.headers = _buildHeaders(this.token, this.countryCode, this.zoneId);
  }

  void clearToken() {
    token = null;
    dio!.options.headers = _buildHeaders(null, countryCode, zoneId);
  }

  Future<void> updateZone(String? newZoneId) async {
    final String? clean = _cleanNonEmpty(newZoneId);
    zoneId = clean;
    if (clean != null) {
      await sharedPreferences.setString(AppConstants.selectedZoneId, clean);
    } else {
      await sharedPreferences.remove(AppConstants.selectedZoneId);
    }
    dio!.options.headers = _buildHeaders(token, countryCode, zoneId);
  }

  Future<Response> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      final Response response = await dio!.get(
        uri,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> getDownload(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    String? filePath,
  }) async {
    final String targetPath;
    if (filePath != null && filePath.trim().isNotEmpty) {
      targetPath = filePath.trim();
    } else {
      final Directory directory = await getApplicationDocumentsDirectory();
      targetPath = path.join(
        directory.path,
        'order_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
    }
    try {
      final Response response = await dio!.download(
        uri,
        targetPath,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on SocketException catch (e) {
      throw SocketException(e.toString());
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> post(
    String uri, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      final Response response = await dio!.post(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> put(
    String uri, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      final Response response = await dio!.put(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }

  Future<Response> delete(
    String uri, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final Response response = await dio!.delete(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
      return response;
    } on FormatException catch (_) {
      throw const FormatException("Unable to process the data");
    } catch (e) {
      rethrow;
    }
  }
}
