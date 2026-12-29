import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/services/partner_pharmacy_service_interface.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PartnerPharmacyController extends ChangeNotifier {
  final PartnerPharmacyServiceInterface partnerPharmacyServiceInterface;
  final SharedPreferences? sharedPreferences;

  PartnerPharmacyController({
    required this.partnerPharmacyServiceInterface,
    this.sharedPreferences,
  });

  List<PartnerPharmacyModel> _pharmacies = <PartnerPharmacyModel>[];
  List<PartnerPharmacyModel> _checkoutPharmacies = <PartnerPharmacyModel>[];
  ZoneModel? _responseZone;
  bool _cartMatched = false;
  bool _isLoading = false;
  bool _isLoadingCheckout = false;
  String? _errorMessage;
  String? _checkoutErrorMessage;
  int? _selectedPharmacyId;
  PartnerPharmacyModel? _fallbackSelectedPharmacy;

  List<PartnerPharmacyModel> get pharmacies =>
      List<PartnerPharmacyModel>.unmodifiable(_pharmacies);

  List<PartnerPharmacyModel> get checkoutPharmacies =>
      List<PartnerPharmacyModel>.unmodifiable(_checkoutPharmacies);

  ZoneModel? get responseZone => _responseZone;
  bool get cartMatched => _cartMatched;
  bool get isLoading => _isLoading;
  bool get isLoadingCheckout => _isLoadingCheckout;
  String? get errorMessage => _errorMessage;
  String? get checkoutErrorMessage => _checkoutErrorMessage;
  int? get selectedPharmacyId => _selectedPharmacyId;

  /// Currently selected partner pharmacy for checkout, or `null` when
  /// M3aak auto-assignment is active.
  PartnerPharmacyModel? get selectedPharmacy {
    final int? targetId = _selectedPharmacyId;
    if (targetId == null) return null;
    for (final PartnerPharmacyModel p in _checkoutPharmacies) {
      if (p.id == targetId) return p;
    }
    for (final PartnerPharmacyModel p in _pharmacies) {
      if (p.id == targetId) return p;
    }
    if (_fallbackSelectedPharmacy?.id == targetId) {
      return _fallbackSelectedPharmacy;
    }
    return null;
  }

  /// First open partner pharmacy in the checkout list that has all cart items.
  PartnerPharmacyModel? get firstAvailableFullMatch {
    for (final PartnerPharmacyModel p in _checkoutPharmacies) {
      if (!p.isClosed && p.matchesAll) {
        return p;
      }
    }
    return null;
  }

  static String? _nonEmpty(String? raw) {
    final String trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  String? _resolveGuestId(String? explicitGuestId, BuildContext? context) {
    final String? cleanExplicit = _nonEmpty(explicitGuestId);
    if (cleanExplicit != null) return cleanExplicit;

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

    if (sharedPreferences != null) {
      final bool hasAuthToken =
          _nonEmpty(sharedPreferences!.getString(AppConstants.userLoginToken)) !=
              null;
      if (hasAuthToken) return null;
      return _nonEmpty(sharedPreferences!.getString(AppConstants.guestId));
    }
    return null;
  }

  /// Fetches partner pharmacies in the active zone (`GET /api/v1/pharmacies`),
  /// or cart-matched pharmacies when [matchCart] is `true`.
  Future<List<PartnerPharmacyModel>> getPharmacies({
    bool force = false,
    bool matchCart = false,
    String? guestId,
    int? addressId,
    int? subZoneId,
    double? lat,
    double? lng,
    BuildContext? context,
  }) async {
    if (matchCart) {
      return getCheckoutMatchedPharmacies(
        guestId: guestId,
        addressId: addressId,
        subZoneId: subZoneId,
        lat: lat,
        lng: lng,
        context: context,
      );
    }
    if (!force && _pharmacies.isNotEmpty) {
      return _pharmacies;
    }
    if (_isLoading) {
      return _pharmacies;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final String? resolvedGuestId = _resolveGuestId(guestId, context);
      final ApiResponseModel apiResponse =
          await partnerPharmacyServiceInterface.getPharmacies(
        matchCart: false,
        guestId: resolvedGuestId,
      );

      final dynamic rawData = apiResponse.response?.data;
      if (apiResponse.response?.statusCode == 200 && rawData is Map) {
        final Map<String, dynamic> map = rawData.map(
          (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
        );
        final PartnerPharmacyResponse parsed =
            PartnerPharmacyResponse.fromJson(map);
        _pharmacies = parsed.pharmacies;
        _responseZone = parsed.zone ?? _responseZone;
      } else {
        _errorMessage = apiResponse.error?.toString();
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _pharmacies;
  }

  /// Fetches cart-matched partner pharmacies for Checkout via
  /// `GET /api/v1/pharmacies/match-cart`. Backend pre-sorts results so
  /// `matches_all == true` pharmacies appear first.
  Future<List<PartnerPharmacyModel>> getCheckoutMatchedPharmacies({
    String? guestId,
    int? addressId,
    int? subZoneId,
    double? lat,
    double? lng,
    BuildContext? context,
  }) async {
    _isLoadingCheckout = true;
    _checkoutErrorMessage = null;
    notifyListeners();

    try {
      final String? resolvedGuestId = _resolveGuestId(guestId, context);
      final ApiResponseModel apiResponse =
          await partnerPharmacyServiceInterface.getPharmacies(
        matchCart: true,
        guestId: resolvedGuestId,
        addressId: addressId,
        subZoneId: subZoneId,
        lat: lat,
        lng: lng,
      );

      final dynamic rawData = apiResponse.response?.data;
      if (apiResponse.response?.statusCode == 200 && rawData is Map) {
        final Map<String, dynamic> map = rawData.map(
          (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
        );
        final PartnerPharmacyResponse parsed =
            PartnerPharmacyResponse.fromJson(map);
        _checkoutPharmacies = parsed.pharmacies;
        _cartMatched = parsed.cartMatched;
        _responseZone = parsed.zone ?? _responseZone;

        // If a previously selected pharmacy does not belong to the active zone's
        // checkout list, fall back cleanly to auto-assign.
        if (_selectedPharmacyId != null &&
            !_checkoutPharmacies
                .any((PartnerPharmacyModel p) => p.id == _selectedPharmacyId)) {
          _selectedPharmacyId = null;
          _fallbackSelectedPharmacy = null;
        }
      } else {
        _checkoutErrorMessage = apiResponse.error?.toString();
      }
    } catch (e) {
      _checkoutErrorMessage = e.toString();
    } finally {
      _isLoadingCheckout = false;
      notifyListeners();
    }

    return _checkoutPharmacies;
  }

  /// Selects a specific partner pharmacy (`pharmacyId`) for checkout,
  /// or `null` to let M3aak auto-assign the best available pharmacy in the zone.
  void selectPharmacy(
    int? pharmacyId, {
    PartnerPharmacyModel? fallbackPharmacy,
    bool notify = true,
  }) {
    _selectedPharmacyId =
        (pharmacyId != null && pharmacyId > 0) ? pharmacyId : null;
    _fallbackSelectedPharmacy =
        _selectedPharmacyId != null ? fallbackPharmacy : null;
    if (notify) {
      notifyListeners();
    }
  }

  void clearSelectedPharmacy({bool notify = true}) {
    _selectedPharmacyId = null;
    _fallbackSelectedPharmacy = null;
    if (notify) {
      notifyListeners();
    }
  }

  /// Clears zone-scoped partner pharmacies & checkout selection when switching zones.
  void clearZoneScopedData({bool notify = true}) {
    _pharmacies = <PartnerPharmacyModel>[];
    _checkoutPharmacies = <PartnerPharmacyModel>[];
    _responseZone = null;
    _cartMatched = false;
    _errorMessage = null;
    _checkoutErrorMessage = null;
    _selectedPharmacyId = null;
    _fallbackSelectedPharmacy = null;
    if (notify) {
      notifyListeners();
    }
  }
}
