import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/banner/controllers/banner_controller.dart';
import 'package:kk_thotix_m3aak/features/cart/controllers/cart_controller.dart';
import 'package:kk_thotix_m3aak/features/deal/controllers/flash_deal_controller.dart';
import 'package:kk_thotix_m3aak/features/home/screens/aster_theme_home_screen.dart';
import 'package:kk_thotix_m3aak/features/home/screens/fashion_theme_home_screen.dart';
import 'package:kk_thotix_m3aak/features/home/screens/home_screens.dart';
import 'package:kk_thotix_m3aak/features/location/controllers/location_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/product_controller.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/services/zone_service_interface.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GpsDetectStatus {
  idle,
  locating,
  covered,
  uncovered,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

/// Result returned by [ZoneController.selectZone].
class ZoneSelectionResult {
  final bool success;
  final bool requiresCartClearConfirmation;
  final ZoneModel? targetZone;
  final int incompatibleItemsCount;
  final List<ZoneIncompatibleCartItem> incompatibleItems;
  final String? errorMessage;

  const ZoneSelectionResult({
    required this.success,
    this.requiresCartClearConfirmation = false,
    this.targetZone,
    this.incompatibleItemsCount = 0,
    this.incompatibleItems = const <ZoneIncompatibleCartItem>[],
    this.errorMessage,
  });
}

typedef ZonePositionFetcher = Future<({double lat, double lng})?> Function();
typedef ZoneCacheClearCallback = Future<void> Function();
typedef ZoneChangedHook = Future<void> Function(ZoneModel zone);

class ZoneController extends ChangeNotifier {
  final ZoneServiceInterface zoneServiceInterface;
  final DioClient dioClient;
  final SharedPreferences sharedPreferences;
  final ZonePositionFetcher? _positionFetcher;
  final ZoneCacheClearCallback? _onClearLocalCache;
  final ZoneChangedHook? _onZoneChanged;

  ZoneController({
    required this.zoneServiceInterface,
    required this.dioClient,
    required this.sharedPreferences,
    ZonePositionFetcher? positionFetcher,
    ZoneCacheClearCallback? onClearLocalCache,
    ZoneChangedHook? onZoneChanged,
  })  : _positionFetcher = positionFetcher,
        _onClearLocalCache = onClearLocalCache,
        _onZoneChanged = onZoneChanged {
    _restorePersistedZone();
  }

  List<ZoneModel> _zones = <ZoneModel>[];
  ZoneModel? _selectedZone;
  ZoneModel? _serverCurrentZone;
  ConfigModel? _fallbackConfig;
  bool _multiZoneEnabled = true;
  int? _defaultZoneId;
  int? _zonesCount;

  bool _isLoadingZones = false;
  Future<List<ZoneModel>>? _inFlightZonesFuture;
  bool _isLoadingSubZones = false;
  String? _subZonesError;
  final Map<int, List<SubZoneModel>> _subZonesByZone =
      <int, List<SubZoneModel>>{};
  bool _isSelecting = false;
  bool _isDetecting = false;
  String? _zonesError;
  GpsDetectStatus _gpsStatus = GpsDetectStatus.idle;
  ZoneDetectResponse? _lastDetectResponse;

  List<ZoneModel> get zones => List<ZoneModel>.unmodifiable(_zones);
  List<ZoneModel> get activeZones =>
      _zones.where((ZoneModel z) => z.isActive).toList(growable: false);
  ZoneModel? get selectedZone => _selectedZone;
  ZoneModel? get serverCurrentZone => _serverCurrentZone;
  bool get isMultiZoneEnabled => _multiZoneEnabled;
  int? get defaultZoneId => _defaultZoneId;
  int? get zonesCount => _zonesCount ?? (_zones.isNotEmpty ? _zones.length : null);

  bool get isLoadingZones => _isLoadingZones;
  bool get isLoadingSubZones => _isLoadingSubZones;
  String? get subZonesError => _subZonesError;
  bool get isSelecting => _isSelecting;
  bool get isDetecting => _isDetecting;
  String? get zonesError => _zonesError;
  GpsDetectStatus get gpsStatus => _gpsStatus;
  ZoneDetectResponse? get lastDetectResponse => _lastDetectResponse;

  List<SubZoneModel> subZonesForZone(int zoneId) =>
      List<SubZoneModel>.unmodifiable(
        _subZonesByZone[zoneId] ?? const <SubZoneModel>[],
      );

  List<SubZoneModel> get activeZoneSubZones {
    final int? zoneId = _selectedZone?.id;
    if (zoneId == null) return const <SubZoneModel>[];
    return subZonesForZone(zoneId);
  }

  String? get persistedZoneId =>
      _nonEmpty(sharedPreferences.getString(AppConstants.selectedZoneId));

  bool get hasSelectedZone => _selectedZone != null || persistedZoneId != null;

  /// True when first-time zone selection should be shown right after onboarding/config.
  bool get needsInitialZoneSelection =>
      _multiZoneEnabled && !hasSelectedZone;

  static String? _nonEmpty(String? raw) {
    final String trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  /// Restores any previously persisted zone immediately on startup so the very
  /// first Home/Config requests carry `X-Zone-Id`.
  void _restorePersistedZone() {
    final String? savedJson =
        _nonEmpty(sharedPreferences.getString(AppConstants.selectedZoneJson));
    if (savedJson != null) {
      try {
        final dynamic decoded = jsonDecode(savedJson);
        if (decoded is Map<String, dynamic>) {
          final ZoneModel parsed = ZoneModel.fromJson(decoded);
          if (parsed.id > 0) {
            _selectedZone = parsed;
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('ZoneController: failed to decode persisted zone JSON: $e');
        }
      }
    }

    final String? effectiveId =
        _selectedZone != null ? _selectedZone!.id.toString() : persistedZoneId;
    if (effectiveId != null) {
      dioClient.updateHeader(null, null, zoneId: effectiveId);
      if (persistedZoneId != effectiveId) {
        unawaited(
          sharedPreferences.setString(AppConstants.selectedZoneId, effectiveId),
        );
      }
    }
  }

  /// Hydrates zone metadata & fallback global contact info from `/api/v1/config`.
  void hydrateFromConfig(ConfigModel? config) {
    if (config == null) return;
    _fallbackConfig = config;
    if (config.multiZoneEnabled != null) {
      _multiZoneEnabled = config.multiZoneEnabled!;
    }
    if (config.zonesCount != null) {
      _zonesCount = config.zonesCount;
    }

    final ZoneModel? srvZone = config.currentZone;
    if (srvZone != null && srvZone.id > 0) {
      _serverCurrentZone = srvZone;
      final String? savedId = persistedZoneId;
      final bool matchesPersisted =
          savedId != null && savedId == srvZone.id.toString();
      final bool matchesSelected =
          _selectedZone != null && _selectedZone!.id == srvZone.id;

      if (matchesSelected || matchesPersisted) {
        _selectedZone = srvZone;
        unawaited(_persistZoneJson(srvZone));
      } else if (!_multiZoneEnabled && _selectedZone == null) {
        _selectedZone = srvZone;
      }
    }
    notifyListeners();
  }

  Future<void> _persistZoneJson(ZoneModel zone) async {
    try {
      await sharedPreferences.setString(
        AppConstants.selectedZoneJson,
        jsonEncode(zone.toJson()),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ZoneController: failed to persist zone JSON: $e');
      }
    }
  }

  /// Fetches all active zones from `GET /api/v1/zones`.
  Future<List<ZoneModel>> fetchZones({bool force = false}) {
    if (_inFlightZonesFuture != null) {
      return _inFlightZonesFuture!;
    }
    if (!force && _zones.isNotEmpty) {
      return Future<List<ZoneModel>>.value(_zones);
    }
    final Future<List<ZoneModel>> future = _doFetchZones();
    _inFlightZonesFuture = future;
    return future.whenComplete(() {
      if (identical(_inFlightZonesFuture, future)) {
        _inFlightZonesFuture = null;
      }
    });
  }

  Future<List<ZoneModel>> _doFetchZones() async {
    _isLoadingZones = true;
    _zonesError = null;
    notifyListeners();

    try {
      final ApiResponseModel apiResponse =
          await zoneServiceInterface.getZones();
      final dynamic data = apiResponse.response?.data;
      if (apiResponse.response?.statusCode == 200 &&
          data is Map<String, dynamic>) {
        final ZoneListResponse parsed = ZoneListResponse.fromJson(data);
        _zones = parsed.zones;
        _multiZoneEnabled = parsed.multiZoneEnabled;
        _defaultZoneId = parsed.defaultZoneId;
        _zonesCount = parsed.zones.length;

        // Refresh persisted selectedZone with fresh contact info & pharmacies count.
        // If a previously persisted zone was deactivated by Admin, clear it so we
        // never continue sending a stale deactivated X-Zone-Id header.
        final String? currentId =
            _selectedZone?.id.toString() ?? persistedZoneId;
        if (currentId != null) {
          final int? parsedId = int.tryParse(currentId);
          if (parsedId != null) {
            final int matchIndex =
                _zones.indexWhere((ZoneModel z) => z.id == parsedId);
            if (matchIndex >= 0) {
              _selectedZone = _zones[matchIndex];
              await _persistZoneJson(_selectedZone!);
            } else if (_zones.isNotEmpty) {
              _selectedZone = null;
              await sharedPreferences.remove(AppConstants.selectedZoneId);
              await sharedPreferences.remove(AppConstants.selectedZoneJson);
              await dioClient.updateZone(null);
            }
          }
        }
      } else {
        _zonesError = apiResponse.error?.toString() ?? 'Failed to load zones';
      }
    } catch (e) {
      _zonesError = e.toString();
    } finally {
      _isLoadingZones = false;
      notifyListeners();
    }

    return _zones;
  }

  /// Fetches details for a specific zone (`GET /api/v1/zones/{id}`) and refreshes it in cache.
  Future<ZoneModel?> fetchZoneDetails(int zoneId) async {
    try {
      final ApiResponseModel apiResponse =
          await zoneServiceInterface.getZoneDetails(zoneId);
      final dynamic data = apiResponse.response?.data;
      if (apiResponse.response?.statusCode == 200 &&
          data is Map<String, dynamic> &&
          data['zone'] is Map<String, dynamic>) {
        final ZoneModel detailed =
            ZoneModel.fromJson(data['zone'] as Map<String, dynamic>);
        _upsertZoneInList(detailed);
        if (_selectedZone?.id == detailed.id) {
          _selectedZone = detailed;
          await _persistZoneJson(detailed);
        }
        notifyListeners();
        return detailed;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ZoneController.fetchZoneDetails error: $e');
      }
    }
    return null;
  }

  /// Fetches sub-zones for a zone (`GET /api/v1/zones/{id}/sub-zones`) with
  /// clean error handling and in-memory caching.
  Future<List<SubZoneModel>> getZoneSubZones(
    int zoneId, {
    bool force = false,
  }) async {
    if (zoneId <= 0) {
      return const <SubZoneModel>[];
    }
    if (!force && _subZonesByZone.containsKey(zoneId)) {
      return subZonesForZone(zoneId);
    }

    _isLoadingSubZones = true;
    _subZonesError = null;
    notifyListeners();

    try {
      final ApiResponseModel apiResponse =
          await zoneServiceInterface.getZoneSubZones(zoneId);
      final dynamic rawData = apiResponse.response?.data;
      if (apiResponse.response?.statusCode == 200 && rawData is Map) {
        final Map<String, dynamic> map = rawData.map(
          (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
        );
        final ZoneSubZonesResponse parsed =
            ZoneSubZonesResponse.fromJson(map);
        if (parsed.status) {
          _subZonesByZone[zoneId] = parsed.subZones;
          if (parsed.zone != null && parsed.zone!.id > 0) {
            _upsertZoneInList(parsed.zone!);
          }
        } else {
          _subZonesError =
              map['message']?.toString() ?? 'Failed to load sub-zones';
        }
      } else {
        _subZonesError =
            apiResponse.error?.toString() ?? 'Failed to load sub-zones';
      }
    } catch (e) {
      _subZonesError = e.toString();
      if (kDebugMode) {
        debugPrint('ZoneController.getZoneSubZones error: $e');
      }
    } finally {
      _isLoadingSubZones = false;
      notifyListeners();
    }

    return subZonesForZone(zoneId);
  }

  /// Detects user's zone via device GPS (`Geolocator`) and `POST /api/v1/zones/detect`.
  Future<ZoneDetectResponse?> detectZoneByGps() async {
    if (_isDetecting) return _lastDetectResponse;
    _isDetecting = true;
    _gpsStatus = GpsDetectStatus.locating;
    _lastDetectResponse = null;
    notifyListeners();

    try {
      double? lat;
      double? lng;

      if (_positionFetcher != null) {
        final ({double lat, double lng})? coords = await _positionFetcher();
        if (coords == null) {
          _gpsStatus = GpsDetectStatus.permissionDenied;
          return null;
        }
        lat = coords.lat;
        lng = coords.lng;
      } else {
        final bool serviceEnabled =
            await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _gpsStatus = GpsDetectStatus.serviceDisabled;
          return null;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied) {
          _gpsStatus = GpsDetectStatus.permissionDenied;
          return null;
        }
        if (permission == LocationPermission.deniedForever) {
          _gpsStatus = GpsDetectStatus.permissionDeniedForever;
          return null;
        }

        final Position position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12),
          ),
        );
        lat = position.latitude;
        lng = position.longitude;
      }

      if (!LocationController.isValidCoordinate(lat, lng)) {
        _gpsStatus = GpsDetectStatus.error;
        return null;
      }

      return await _callDetectApi(lat: lat, lng: lng);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ZoneController.detectZoneByGps error: $e');
      }
      _gpsStatus = GpsDetectStatus.error;
      return null;
    } finally {
      _isDetecting = false;
      notifyListeners();
    }
  }

  /// Calls `POST /api/v1/zones/detect` directly using coordinates.
  Future<ZoneDetectResponse?> detectZoneByCoordinates(
    double lat,
    double lng,
  ) async {
    if (!LocationController.isValidCoordinate(lat, lng)) {
      _gpsStatus = GpsDetectStatus.error;
      notifyListeners();
      return null;
    }
    _isDetecting = true;
    _gpsStatus = GpsDetectStatus.locating;
    notifyListeners();
    try {
      return await _callDetectApi(lat: lat, lng: lng);
    } finally {
      _isDetecting = false;
      notifyListeners();
    }
  }

  /// Calls `POST /api/v1/zones/detect` using governorate/city/zip fallback fields.
  Future<ZoneDetectResponse?> detectZoneByAddress({
    String? governorate,
    String? city,
    String? zip,
  }) async {
    _isDetecting = true;
    _gpsStatus = GpsDetectStatus.locating;
    notifyListeners();
    try {
      return await _callDetectApi(
        governorate: governorate,
        city: city,
        zip: zip,
      );
    } finally {
      _isDetecting = false;
      notifyListeners();
    }
  }

  Future<ZoneDetectResponse?> _callDetectApi({
    double? lat,
    double? lng,
    String? governorate,
    String? city,
    String? zip,
  }) async {
    final ApiResponseModel apiResponse = await zoneServiceInterface.detectZone(
      lat: lat,
      lng: lng,
      governorate: governorate,
      city: city,
      zip: zip,
    );
    final dynamic data = apiResponse.response?.data;
    if (apiResponse.response?.statusCode == 200 &&
        data is Map<String, dynamic>) {
      final ZoneDetectResponse parsed = ZoneDetectResponse.fromJson(data);
      _lastDetectResponse = parsed;
      _gpsStatus = parsed.covered && parsed.zone != null
          ? GpsDetectStatus.covered
          : GpsDetectStatus.uncovered;
      return parsed;
    }
    _gpsStatus = GpsDetectStatus.error;
    return ZoneDetectResponse(
      status: false,
      covered: false,
      errorMessage: apiResponse.error?.toString(),
    );
  }

  void clearDetectResult() {
    _gpsStatus = GpsDetectStatus.idle;
    _lastDetectResponse = null;
    notifyListeners();
  }

  String? _resolveGuestId(String? explicitGuestId, BuildContext? context) {
    if (_nonEmpty(explicitGuestId) != null) return explicitGuestId!.trim();
    final BuildContext? ctx = context ?? Get.context;
    if (ctx != null) {
      try {
        final AuthController auth =
            Provider.of<AuthController>(ctx, listen: false);
        if (!auth.isLoggedIn()) {
          return _nonEmpty(auth.getGuestToken());
        }
        return null;
      } catch (_) {}
    }
    final bool hasAuthToken =
        _nonEmpty(sharedPreferences.getString(AppConstants.userLoginToken)) !=
            null;
    if (hasAuthToken) return null;
    return _nonEmpty(sharedPreferences.getString(AppConstants.guestId)) ?? '1';
  }

  /// Switches the active delivery zone with cart compatibility guard & full cache isolation.
  Future<ZoneSelectionResult> selectZone(
    ZoneModel zone, {
    bool clearCartIfIncompatible = false,
    String? guestId,
    BuildContext? context,
  }) async {
    if (_isSelecting) {
      return const ZoneSelectionResult(success: false);
    }

    _isSelecting = true;
    notifyListeners();

    try {
      final String? resolvedGuestId = _resolveGuestId(guestId, context);

      final ApiResponseModel selectApiResp =
          await zoneServiceInterface.selectZone(
        zoneId: zone.id,
        guestId: resolvedGuestId,
      );

      final dynamic rawData = selectApiResp.response?.data;
      if (selectApiResp.response?.statusCode != 200 ||
          rawData is! Map<String, dynamic>) {
        return ZoneSelectionResult(
          success: false,
          targetZone: zone,
          errorMessage:
              selectApiResp.error?.toString() ?? 'Failed to select zone',
        );
      }

      final ZoneSelectResponse parsed = ZoneSelectResponse.fromJson(rawData);
      if (!parsed.status) {
        return ZoneSelectionResult(
          success: false,
          targetZone: parsed.zone ?? zone,
          errorMessage: parsed.errorMessage ?? 'Failed to select zone',
        );
      }

      bool didClearCart = false;
      if (!parsed.cartCompatible) {
        if (!clearCartIfIncompatible) {
          return ZoneSelectionResult(
            success: false,
            requiresCartClearConfirmation: true,
            targetZone: parsed.zone ?? zone,
            incompatibleItemsCount: parsed.incompatibleItemsCount,
            incompatibleItems: parsed.incompatibleItems,
          );
        }

        final ApiResponseModel clearResp = await zoneServiceInterface.clearCart(
          guestId: resolvedGuestId,
        );
        final int? clearStatus = clearResp.response?.statusCode;
        if (clearStatus == null || clearStatus < 200 || clearStatus >= 300) {
          return ZoneSelectionResult(
            success: false,
            targetZone: parsed.zone ?? zone,
            errorMessage:
                clearResp.error?.toString() ?? 'Failed to clear cart',
          );
        }
        didClearCart = true;
        // Re-sync zone selection on backend now that incompatible cart items are cleared,
        // ensuring server-side users.zone_id matches the newly selected zone.
        try {
          await zoneServiceInterface.selectZone(
            zoneId: zone.id,
            guestId: resolvedGuestId,
          );
        } catch (_) {}
      }

      final ZoneModel finalZone = parsed.zone ?? zone;

      // 1. Update DioClient X-Zone-Id header & persist selectedZoneId.
      await dioClient.updateZone(finalZone.id.toString());
      // 2. Persist full ZoneModel JSON so contact info is instant on cold start.
      await _persistZoneJson(finalZone);
      _selectedZone = finalZone;
      _upsertZoneInList(finalZone);

      // 3. Clear Drift SQLite / web cache so stale zone responses can NEVER leak.
      await _clearLocalCache();

      // 4. Clear in-memory banners/search & reload zone-scoped controllers.
      final BuildContext? ctx =
          (context != null && context.mounted) ? context : Get.context;
      if (ctx != null && ctx.mounted) {
        await _reloadAppDataForNewZone(ctx, clearedCart: didClearCart);
      }
      if (_onZoneChanged != null) {
        await _onZoneChanged(finalZone);
      }

      return ZoneSelectionResult(
        success: true,
        targetZone: finalZone,
      );
    } catch (e) {
      return ZoneSelectionResult(
        success: false,
        targetZone: zone,
        errorMessage: e.toString(),
      );
    } finally {
      _isSelecting = false;
      notifyListeners();
    }
  }

  void _upsertZoneInList(ZoneModel zone) {
    final int idx = _zones.indexWhere((ZoneModel z) => z.id == zone.id);
    if (idx >= 0) {
      _zones = List<ZoneModel>.from(_zones)..[idx] = zone;
    }
  }

  Future<void> _clearLocalCache() async {
    if (_onClearLocalCache != null) {
      await _onClearLocalCache();
      return;
    }
    try {
      if (kIsWeb) {
        final List<String> cacheKeys = sharedPreferences
            .getKeys()
            .where((String k) => k.startsWith('z:') || k.startsWith('l:'))
            .toList(growable: false);
        for (final String key in cacheKeys) {
          await sharedPreferences.remove(key);
        }
      } else {
        await database.clearCacheResponses();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ZoneController._clearLocalCache error: $e');
      }
    }
  }

  Future<void> _reloadAppDataForNewZone(
    BuildContext context, {
    required bool clearedCart,
  }) async {
    // 1. Immediately clear zone-sensitive in-memory controllers.
    try {
      Provider.of<BannerController>(context, listen: false)
          .clearBanners(notify: true);
    } catch (_) {}

    try {
      Provider.of<SearchProductController>(context, listen: false)
          .cleanSearchProduct(notify: true);
    } catch (_) {}

    try {
      Provider.of<ProductController>(context, listen: false)
          .clearZoneScopedData(notify: true);
    } catch (_) {}

    try {
      Provider.of<PartnerPharmacyController>(context, listen: false)
          .clearZoneScopedData(notify: true);
    } catch (_) {}

    if (clearedCart) {
      try {
        Provider.of<CartController>(context, listen: false)
            .resetCartList(isUpdate: true);
      } catch (_) {}
    }

    // 2. Refresh config + home data (banners, pharmacies/sellers, products, cart).
    try {
      final SplashController splashController =
          Provider.of<SplashController>(context, listen: false);
      final String? activeTheme = splashController.configModel?.activeTheme;

      unawaited(
        splashController.initConfig(context, null, (ConfigModel? freshConfig) {
          hydrateFromConfig(freshConfig);
        }),
      );

      try {
        unawaited(
          Provider.of<FlashDealController>(context, listen: false)
              .getFlashDealList(true, true),
        );
      } catch (_) {}

      if (activeTheme == 'default') {
        unawaited(HomePage.loadData(true));
      } else if (activeTheme == 'theme_aster' || activeTheme == null) {
        unawaited(AsterThemeHomeScreen.loadData(true));
      } else {
        unawaited(FashionThemeHomePage.loadData(true));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ZoneController._reloadAppDataForNewZone error: $e');
      }
    }
  }

  // ── Per-Zone Contact Info Getters (with graceful global ConfigModel fallback) ─

  ConfigModel? _resolveFallbackConfig([ConfigModel? explicitConfig]) {
    if (explicitConfig != null) return explicitConfig;
    if (_fallbackConfig != null) return _fallbackConfig;
    final BuildContext? ctx = Get.context;
    if (ctx != null) {
      try {
        return Provider.of<SplashController>(ctx, listen: false).configModel;
      } catch (_) {}
    }
    return null;
  }

  /// Active zone phone (falls back to zone WhatsApp, then global `companyPhone`).
  String? get activeContactPhone => resolveContactPhone();

  /// Active zone WhatsApp number (falls back to zone phone, then global `companyPhone`).
  String? get activeContactWhatsApp => resolveContactWhatsApp();

  /// Active zone email (falls back to global `companyEmail`).
  String? get activeContactEmail => resolveContactEmail();

  /// Active zone localized street address (`null` if not configured).
  String? activeContactAddress(bool isArabic) =>
      _nonEmpty(_selectedZone?.localizedAddress(isArabic));

  /// Active zone localized working hours (`null` if not configured).
  String? activeWorkingHours(bool isArabic) =>
      _nonEmpty(_selectedZone?.localizedWorkingHours(isArabic));

  /// Active zone support note (`null` if not configured).
  String? get activeSupportNote => _nonEmpty(_selectedZone?.contact?.supportNote);

  String? resolveContactPhone([ConfigModel? fallbackConfig]) {
    final String? zonePhone = _nonEmpty(_selectedZone?.contact?.phone) ??
        _nonEmpty(_selectedZone?.contact?.whatsapp);
    if (zonePhone != null) return zonePhone;
    return _nonEmpty(_resolveFallbackConfig(fallbackConfig)?.companyPhone);
  }

  String? resolveContactWhatsApp([ConfigModel? fallbackConfig]) {
    final String? zoneWa = _nonEmpty(_selectedZone?.contact?.whatsapp) ??
        _nonEmpty(_selectedZone?.contact?.phone);
    if (zoneWa != null) return zoneWa;
    return _nonEmpty(_resolveFallbackConfig(fallbackConfig)?.companyPhone);
  }

  String? resolveContactEmail([ConfigModel? fallbackConfig]) {
    final String? zoneEmail = _nonEmpty(_selectedZone?.contact?.email);
    if (zoneEmail != null) return zoneEmail;
    return _nonEmpty(_resolveFallbackConfig(fallbackConfig)?.companyEmail);
  }

  /// Groups active zones by localized governorate for the Select Zone screen.
  Map<String, List<ZoneModel>> groupedZones({
    required bool isArabic,
    String query = '',
    String otherLabel = '',
  }) {
    final Map<String, List<ZoneModel>> grouped = <String, List<ZoneModel>>{};
    for (final ZoneModel zone in activeZones) {
      if (!zone.matchesQuery(query)) continue;
      final String gov = zone.localizedGovernorate(isArabic);
      final String key = gov.isNotEmpty
          ? gov
          : (otherLabel.isNotEmpty ? otherLabel : (isArabic ? 'مناطق أخرى' : 'Other Areas'));
      grouped.putIfAbsent(key, () => <ZoneModel>[]).add(zone);
    }
    return grouped;
  }
}
