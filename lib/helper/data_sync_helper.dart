import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:kk_thotix_m3aak/common/enums/data_source_enum.dart';
import 'package:kk_thotix_m3aak/data/local/cache_response.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/data/reposotories/data_sync_repo.dart';
import 'package:kk_thotix_m3aak/helper/api_checker.dart';

class DataSyncHelper {
  /// Generic method to fetch data from local and remote sources.
  /// Set [skipLocal] to `true` on explicit pull-to-refresh so stale/deleted
  /// cached entries are never flashed before the live response arrives.
  static Future<void> fetchAndSyncData({
    required Future<ApiResponseModel<CacheResponseData>> Function() fetchFromLocal,
    required Future<ApiResponseModel<Response>> Function() fetchFromClient,
    required Function(dynamic, DataSourceEnum source) onResponse,
    bool skipLocal = false,
    VoidCallback? onError,
  }) async {
    bool deliveredLocal = false;
    if (!skipLocal) {
      final localResponse = await fetchFromLocal();
      if (localResponse.isSuccess) {
        final decoded = normalizeJson(localResponse.response!.response);
        final decoded2 = normalizeJson(decoded);
        deliveredLocal = true;
        onResponse(decoded2, DataSourceEnum.local);
      }
    }

    final clientResponse = await fetchFromClient();
    if (clientResponse.isSuccess) {
      final decoded = normalizeJson(clientResponse.response?.data);
      final decoded2 = normalizeJson(decoded);
      onResponse(decoded2, DataSourceEnum.client);
    } else {
      if (clientResponse.error == DataSyncRepo.staleZoneError) {
        return;
      }
      if (!deliveredLocal) {
        onError?.call();
      }
      ApiChecker.checkApi(clientResponse);
    }
  }
}
dynamic normalizeJson(dynamic data) {
  if (data is String) {
    try {
      return jsonDecode(data);
    } catch (_) {
      return data; // keep as-is if it's not JSON
    }
  }
  return data;
}