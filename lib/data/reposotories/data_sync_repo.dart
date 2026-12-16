import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:kk_thotix_m3aak/common/enums/data_source_enum.dart';
import 'package:kk_thotix_m3aak/common/enums/local_caches_type_enum.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/local/cache_response.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/data/reposotories/data_sync_repo_interface.dart';
import 'package:kk_thotix_m3aak/helper/db_helper.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DataSyncRepo implements DataSyncRepoInterface {
  static const String staleZoneError = '__m3aak_stale_zone__';
  static const String _cachedAtHeaderKey = '__m3aak_cached_at_ms';
  static const Duration defaultCacheTtl = Duration(minutes: 5);

  final DioClient dioClient;
  final SharedPreferences? sharedPreferences;

  DataSyncRepo({required this.dioClient, required this.sharedPreferences});

  /// Strips sensitive auth headers (`Authorization`, `Cookie`) before persisting
  /// response metadata to local SQLite/SharedPreferences cache.
  static Map<String, dynamic> sanitizeHeadersForCache(
    Map<String, dynamic>? headers,
  ) {
    if (headers == null || headers.isEmpty) {
      return <String, dynamic>{};
    }
    final Map<String, dynamic> sanitized = <String, dynamic>{};
    headers.forEach((String key, dynamic value) {
      final String lower = key.toLowerCase();
      if (lower == 'authorization' || lower == 'cookie' || lower == 'set-cookie') {
        return;
      }
      sanitized[key] = value;
    });
    return sanitized;
  }

  /// Multi-Zone & Language isolated cache key helper.
  static String zoneCacheKey(
    String uri, {
    String? zoneId,
    String? langCode,
  }) {
    final String cleanZone = (zoneId ?? '').trim();
    final String cleanLang = (langCode ?? '').trim().toLowerCase();
    final StringBuffer prefix = StringBuffer();
    if (cleanZone.isNotEmpty) {
      prefix.write('z:$cleanZone:');
    }
    if (cleanLang.isNotEmpty) {
      prefix.write('l:$cleanLang:');
    }
    return prefix.isEmpty ? uri : '${prefix.toString()}:$uri';
  }

  String _cacheKey(String uri) => zoneCacheKey(
        uri,
        zoneId: dioClient.currentZoneId ?? 'all',
        langCode: dioClient.langCode,
      );

  @override
  Future<ApiResponseModel<T>> fetchData<T>(
    String uri,
    DataSourceEnum source,
  ) async {
    try {
      return source == DataSourceEnum.client || _isACachesDisable()
          ? await _fetchFromClient<T>(uri)
          : await _fetchFromLocalCache<T>(uri);
    } catch (e) {
      debugPrint('DataSyncRepo: ===> $source $e ($uri)');
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  Future<ApiResponseModel<T>> _fetchFromClient<T>(String uri) async {
    // Snapshot zone + cache key BEFORE the async network call so an in-flight
    // response from Zone A can never be written under Zone B's cache key.
    final String? requestZoneId = dioClient.currentZoneId;
    final String cacheKey = _cacheKey(uri);
    final response = await dioClient.get(uri);

    if (dioClient.currentZoneId != requestZoneId) {
      if (kDebugMode) {
        debugPrint(
          'DataSyncRepo: discarded stale response for $uri (zone changed $requestZoneId -> ${dioClient.currentZoneId})',
        );
      }
      return ApiResponseModel.withError(staleZoneError);
    }

    final Map<String, dynamic> safeHeaders =
        sanitizeHeadersForCache(dioClient.dio?.options.headers);
    safeHeaders[_cachedAtHeaderKey] = DateTime.now().millisecondsSinceEpoch;

    final cacheData = CacheResponseCompanion(
      endPoint: Value(cacheKey),
      header: Value(jsonEncode(safeHeaders)),
      response: Value(jsonEncode(response.data)),
      isSuccess: Value(response.statusCode == 200),
    );

    if (kIsWeb && _isWebCachesActive()) {
      _cacheResponseWeb(cacheKey, cacheData);
    }

    if (!kIsWeb && _isAppCachesActive()) {
      await DbHelper.insertOrUpdate(id: cacheKey, data: cacheData);
    }

    return ApiResponseModel.withSuccess(response as T);
  }

  bool _isWebCachesActive() =>
      (AppConstants.cachesType == LocalCachesTypeEnum.all ||
          AppConstants.cachesType == LocalCachesTypeEnum.web);
  bool _isAppCachesActive() =>
      (AppConstants.cachesType == LocalCachesTypeEnum.all ||
          AppConstants.cachesType == LocalCachesTypeEnum.app);
  bool _isACachesDisable() =>
      AppConstants.cachesType == LocalCachesTypeEnum.none;

  void _cacheResponseWeb(String cacheKey, CacheResponseCompanion cacheData) {
    final cacheJson = CacheResponseData(
      id: 0,
      endPoint: cacheData.endPoint.value,
      header: cacheData.header.value,
      response: cacheData.response.value,
      isSuccess: true,
    ).toJson();
    sharedPreferences?.setString(cacheKey, jsonEncode(cacheJson));
  }

  Future<ApiResponseModel<T>> _fetchFromLocalCache<T>(String uri) async {
    final String cacheKey = _cacheKey(uri);
    CacheResponseData? cacheData;

    if (kIsWeb) {
      final cachedJson = sharedPreferences?.getString(cacheKey);
      if (cachedJson != null) {
        cacheData = CacheResponseData.fromJson(jsonDecode(cachedJson));
      }
    } else {
      cacheData = await database.getCacheResponseById(cacheKey);
    }

    if (cacheData != null && cacheData.isSuccess && !_isCacheExpired(cacheData)) {
      return ApiResponseModel.withSuccess(cacheData as T);
    } else {
      return ApiResponseModel.withError("No local data found for $uri");
    }
  }

  bool _isCacheExpired(CacheResponseData cacheData) {
    try {
      final dynamic decoded = jsonDecode(cacheData.header);
      if (decoded is Map && decoded[_cachedAtHeaderKey] is int) {
        final int cachedAtMs = decoded[_cachedAtHeaderKey] as int;
        final int ageMs = DateTime.now().millisecondsSinceEpoch - cachedAtMs;
        return ageMs > defaultCacheTtl.inMilliseconds;
      }
    } catch (_) {
      // Fall through: legacy rows without timestamp are refreshed by client.
    }
    return false;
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
  Future get(String id) {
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
}
