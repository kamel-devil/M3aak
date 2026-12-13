import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kk_thotix_m3aak/data/local/cache_response.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/data/reposotories/data_sync_repo.dart';
import 'package:kk_thotix_m3aak/features/deal/domain/models/flash_deal_model.dart';
import 'package:kk_thotix_m3aak/features/deal/domain/services/flash_deal_service_interface.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/helper/api_checker.dart';
import 'package:kk_thotix_m3aak/helper/data_sync_helper.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

class FlashDealController extends ChangeNotifier {
  final FlashDealServiceInterface flashDealServiceInterface;
  FlashDealController({required this.flashDealServiceInterface});

  FlashDealModel? _flashDeal;
  final List<Product> _flashDealList = [];
  Duration? _duration;
  Timer? _timer;
  FlashDealModel? get flashDeal => _flashDeal;
  List<Product> get flashDealList => _flashDealList;
  Duration? get duration => _duration;
  int? _currentIndex;
  int? get currentIndex => _currentIndex;

  void _startCountdownTimer(DateTime endTime) {
    _duration = endTime.difference(DateTime.now());
    _timer?.cancel();
    _timer = null;
    if (_duration == null || _duration!.isNegative || _duration == Duration.zero) {
      _duration = Duration.zero;
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (_duration == null || _duration! <= const Duration(seconds: 1)) {
        _duration = Duration.zero;
        timer.cancel();
        _timer = null;
      } else {
        _duration = _duration! - const Duration(seconds: 1);
      }
      notifyListeners();
    });
  }

  Future<void> getFlashDealList(bool reload, bool notify) async {
    final CacheResponseData? localData =
        await database.getCacheResponseById(AppConstants.flashDealUri);
    CacheResponseData? localData2;

    if (localData != null) {
      try {
        final dynamic normalizedData = normalizeJson(localData.response);
        if (normalizedData is Map<String, dynamic>) {
          _flashDeal = FlashDealModel.fromJson(normalizedData);

          if (_flashDeal!.id != null && _flashDeal!.endDate != null) {
            final DateTime endTime =
                DateFormat("yyyy-MM-dd").parse(_flashDeal!.endDate!).add(
                      const Duration(days: 2),
                    );
            _startCountdownTimer(endTime);

            localData2 = await database
                .getCacheResponseById(AppConstants.flashDealProductUri);

            if (localData2 != null) {
              _flashDealList.clear();
              final dynamic products = normalizeJson(localData2.response);
              if (products is List) {
                for (final dynamic flashDeal in products) {
                  _flashDealList.add(Product.fromJson(flashDeal));
                }
                _currentIndex = 0;
              }
            }
          }
        }
      } catch (_) {
        _flashDealList.clear();
      }
      notifyListeners();
    }

    if (_flashDealList.isEmpty || reload) {
      final ApiResponseModel apiResponse =
          await flashDealServiceInterface.getFlashDeal();
      if (apiResponse.response != null &&
          apiResponse.response!.statusCode == 200) {
        _flashDeal = FlashDealModel.fromJson(apiResponse.response!.data);

        final Map<String, dynamic> safeDealHeaders =
            DataSyncRepo.sanitizeHeadersForCache(
          apiResponse.response!.headers.map,
        );
        final CacheResponseCompanion dealEntry = CacheResponseCompanion(
          endPoint: const Value(AppConstants.flashDealUri),
          header: Value(jsonEncode(safeDealHeaders)),
          response: Value(jsonEncode(apiResponse.response!.data)),
        );
        if (localData != null) {
          await database.updateCacheResponse(
              AppConstants.flashDealUri, dealEntry);
        } else {
          await database.insertCacheResponse(dealEntry);
        }

        if (_flashDeal!.id != null && _flashDeal!.endDate != null) {
          final DateTime endTime =
              DateFormat("yyyy-MM-dd").parse(_flashDeal!.endDate!).add(
                    const Duration(days: 2),
                  );
          _startCountdownTimer(endTime);

          final ApiResponseModel megaDealResponse =
              await flashDealServiceInterface.get(_flashDeal!.id.toString());

          if (megaDealResponse.response != null &&
              megaDealResponse.response!.statusCode == 200) {
            _flashDealList.clear();
            final dynamic responseData = megaDealResponse.response!.data;
            if (responseData is List) {
              for (final dynamic flashDeal in responseData) {
                _flashDealList.add(Product.fromJson(flashDeal));
              }
              _currentIndex = 0;
            }

            final Map<String, dynamic> safeProdHeaders =
                DataSyncRepo.sanitizeHeadersForCache(
              megaDealResponse.response!.headers.map,
            );
            final CacheResponseCompanion prodEntry = CacheResponseCompanion(
              endPoint: const Value(AppConstants.flashDealProductUri),
              header: Value(jsonEncode(safeProdHeaders)),
              response: Value(jsonEncode(megaDealResponse.response!.data)),
            );
            if (localData2 != null) {
              await database.updateCacheResponse(
                AppConstants.flashDealProductUri,
                prodEntry,
              );
            } else {
              await database.insertCacheResponse(prodEntry);
            }
            notifyListeners();
          } else {
            ApiChecker.checkApi(megaDealResponse);
          }
        } else {
          _flashDealList.clear();
          _duration = Duration.zero;
          _timer?.cancel();
          notifyListeners();
        }
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    }
  }

  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
