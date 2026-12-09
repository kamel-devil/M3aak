import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/location/domain/models/place_details_model.dart';
import 'package:kk_thotix_m3aak/features/location/domain/models/prediction_model.dart';
import 'package:kk_thotix_m3aak/features/location/domain/services/location_service_interface.dart';
import 'package:kk_thotix_m3aak/main.dart';

class LocationController with ChangeNotifier {
  final LocationServiceInterface locationServiceInterface;
  LocationController({required this.locationServiceInterface});

  /// Safe Egypt fallback (Tanta, Gharbia — primary M3aak service hub) so the
  /// map never jumps to Null Island `(0, 0)` when GPS is denied/unavailable.
  static const double defaultEgyptLatitude = 30.7865;
  static const double defaultEgyptLongitude = 31.0004;

  static Position _defaultPosition() => Position(
        longitude: defaultEgyptLongitude,
        latitude: defaultEgyptLatitude,
        timestamp: DateTime.now(),
        accuracy: 1,
        altitude: 1,
        heading: 1,
        speed: 1,
        speedAccuracy: 1,
        altitudeAccuracy: 1,
        headingAccuracy: 1,
      );

  static bool isValidCoordinate(double lat, double lng) {
    if (!lat.isFinite || !lng.isFinite) return false;
    if (lat == 0.0 && lng == 0.0) return false;
    return lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
  }

  Position _position = _defaultPosition();
  Position _pickPosition = _defaultPosition();
  bool _loading = false;
  bool get loading => _loading;
  bool _isBilling = true;
  bool get isBilling => _isBilling;
  final TextEditingController _locationController = TextEditingController();

  Position get position => _position;
  Position get pickPosition => _pickPosition;
  Placemark _address = const Placemark();
  Placemark? _pickAddress = const Placemark();

  Placemark get address => _address;
  Placemark? get pickAddress => _pickAddress;

  TextEditingController get locationController => _locationController;

  bool _buttonDisabled = true;
  bool _changeAddress = true;
  GoogleMapController? _mapController;

  PredictionListModel? _predictionListModel;
  PredictionListModel? get predictionListModel => _predictionListModel;

  bool _updateAddAddressData = true;

  bool get buttonDisabled => _buttonDisabled;
  GoogleMapController? get mapController => _mapController;

  void setLocationController(String text) {
    _locationController.text = text;
  }

  Future<bool> _ensureLocationPermission() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<void> getCurrentLocation(
    BuildContext context,
    bool fromAddress, {
    GoogleMapController? mapController,
  }) async {
    _loading = true;
    notifyListeners();

    Position myPosition = _defaultPosition();
    try {
      final bool granted = await _ensureLocationPermission();
      if (granted) {
        final Position newLocalData = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
        if (isValidCoordinate(newLocalData.latitude, newLocalData.longitude)) {
          myPosition = newLocalData;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('GPS fetch error, falling back to Egypt default: $e');
      }
    }

    if (fromAddress) {
      _position = myPosition;
    } else {
      _pickPosition = myPosition;
    }

    if (mapController != null) {
      mapController.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(myPosition.latitude, myPosition.longitude),
            zoom: 16,
          ),
        ),
      );
    }

    Placemark myPlaceMark = const Placemark();
    try {
      final BuildContext? ctx = Get.context;
      if (ctx != null && ctx.mounted) {
        final String resolved = await getAddressFromGeocode(
          LatLng(myPosition.latitude, myPosition.longitude),
          ctx,
        );
        myPlaceMark =
            Placemark(name: resolved, locality: '', postalCode: '', country: '');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Geocode error: $e');
      }
    }

    if (fromAddress) {
      _address = myPlaceMark;
      _locationController.text = placeMarkToAddress(_address);
    } else {
      _pickAddress = myPlaceMark;
    }
    _loading = false;
    notifyListeners();
  }

  void updateMapPosition(
    CameraPosition? position,
    bool fromAddress,
    String? address,
    BuildContext context,
  ) async {
    if (_updateAddAddressData && position != null) {
      _loading = true;
      try {
        final Position updated = Position(
          latitude: position.target.latitude,
          longitude: position.target.longitude,
          timestamp: DateTime.now(),
          heading: 1,
          accuracy: 1,
          altitude: 1,
          speedAccuracy: 1,
          speed: 1,
          altitudeAccuracy: 1,
          headingAccuracy: 1,
        );
        if (fromAddress) {
          _position = updated;
        } else {
          _pickPosition = updated;
        }
        if (_changeAddress) {
          final String resolvedAddress = await getAddressFromGeocode(
            LatLng(position.target.latitude, position.target.longitude),
            context,
          );
          if (fromAddress) {
            _address = Placemark(name: resolvedAddress);
          } else {
            _pickAddress = Placemark(name: resolvedAddress);
          }

          if (address != null) {
            _locationController.text = address;
          } else if (fromAddress) {
            _locationController.text = placeMarkToAddress(_address);
          }
        } else {
          _changeAddress = true;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('updateMapPosition error: $e');
        }
      }
      _loading = false;
      notifyListeners();
    } else {
      _updateAddAddressData = true;
    }
  }

  void setLocation(
    String? placeID,
    String? address,
    GoogleMapController? mapController,
  ) async {
    _loading = true;
    notifyListeners();
    try {
      final ApiResponseModel response =
          await locationServiceInterface.getPlaceDetails(placeID);
      if (response.response?.statusCode == 200 &&
          response.response?.data is Map<String, dynamic>) {
        final PlaceDetailsModel detail =
            PlaceDetailsModel.fromJson(response.response!.data);
        final double lat =
            detail.location?.latitude ?? defaultEgyptLatitude;
        final double lng =
            detail.location?.longitude ?? defaultEgyptLongitude;

        if (isValidCoordinate(lat, lng)) {
          _pickPosition = Position(
            longitude: lng,
            latitude: lat,
            timestamp: DateTime.now(),
            accuracy: 1,
            altitude: 1,
            heading: 1,
            speed: 1,
            speedAccuracy: 1,
            altitudeAccuracy: 1,
            headingAccuracy: 1,
          );
          _pickAddress = Placemark(name: address);
          _changeAddress = false;

          if (mapController != null) {
            mapController.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: LatLng(lat, lng), zoom: 16),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('setLocation error: $e');
      }
    }
    _loading = false;
    notifyListeners();
  }

  void disableButton() {
    _buttonDisabled = true;
    notifyListeners();
  }

  void setAddAddressData() {
    _position = _pickPosition;
    _address = _pickAddress ?? const Placemark();
    _locationController.text = placeMarkToAddress(_address);
    _updateAddAddressData = false;
    notifyListeners();
  }

  void setPickData() {
    _pickPosition = _position;
    _pickAddress = _address;
    _locationController.text = placeMarkToAddress(_address);
  }

  void setMapController(GoogleMapController mapController) {
    _mapController = mapController;
  }

  Future<String> getAddressFromGeocode(
    LatLng latLng,
    BuildContext context,
  ) async {
    if (!isValidCoordinate(latLng.latitude, latLng.longitude)) {
      return '';
    }
    final ApiResponseModel response =
        await locationServiceInterface.getAddressFromGeocode(latLng);
    String address = '';
    final dynamic data = response.response?.data;
    if (response.response?.statusCode == 200 &&
        data is Map &&
        data['status'] == 'OK' &&
        data['results'] is List &&
        (data['results'] as List).isNotEmpty) {
      address = data['results'][0]['formatted_address']?.toString() ?? '';
    }
    return address;
  }

  Future<List<Suggestions>> searchLocation(
    BuildContext context,
    String text,
  ) async {
    if (text.isNotEmpty) {
      _predictionListModel = null;
      final ApiResponseModel response =
          await locationServiceInterface.searchLocation(text);
      final dynamic data = response.response?.data;
      if (response.response?.statusCode == 200 &&
          data is Map<String, dynamic>) {
        _predictionListModel = PredictionListModel.fromJson(data);
      }
    }
    return _predictionListModel?.suggestions ?? [];
  }

  String placeMarkToAddress(Placemark placeMark) {
    return '${placeMark.name ?? ''} ${placeMark.subAdministrativeArea ?? ''} ${placeMark.isoCountryCode ?? ''}'
        .trim();
  }

  void isBillingChanged(bool change) {
    _isBilling = change;
    notifyListeners();
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }
}
