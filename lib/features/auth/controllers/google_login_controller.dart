import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

class GoogleSignInController with ChangeNotifier {
  static const List<String> _scopes = <String>['email', 'profile'];

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  GoogleSignInAccount? googleAccount;
  GoogleSignInClientAuthorization? auth;
  String? idToken;
  String errorMessage = '';
  bool wasCanceled = false;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authEventSub;

  GoogleSignInController() {
    _ensureInitialized();
  }

  Future<void> _ensureInitialized() {
    if (_isInitialized) return Future<void>.value();
    return _initFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      final bool isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
      final String? clientId = isIos && AppConstants.googleIosClientId.trim().isNotEmpty
          ? AppConstants.googleIosClientId.trim()
          : null;

      await _googleSignIn.initialize(
        clientId: clientId,
        serverClientId: AppConstants.googleServerClientId.trim(),
      );

      await _authEventSub?.cancel();
      _authEventSub =
          _googleSignIn.authenticationEvents.listen(_handleAuthenticationEvent);
      _isInitialized = true;
    } catch (e) {
      errorMessage = _errorMessageFromSignInException(e);
      _isInitialized = false;
      _initFuture = null;
      notifyListeners();
    }
  }

  Future<void> _handleAuthenticationEvent(
      GoogleSignInAuthenticationEvent event) async {
    googleAccount = switch (event) {
      GoogleSignInAuthenticationEventSignIn() => event.user,
      GoogleSignInAuthenticationEventSignOut() => null,
    };

    if (googleAccount != null) {
      idToken = googleAccount!.authentication.idToken;
      auth = await googleAccount!.authorizationClient
          .authorizationForScopes(_scopes);
    } else {
      auth = null;
      idToken = null;
    }

    notifyListeners();
  }

  Future<void> login() async {
    try {
      errorMessage = '';
      wasCanceled = false;
      googleAccount = null;
      auth = null;
      idToken = null;

      if (AppConstants.googleServerClientId.trim().isEmpty ||
          AppConstants.googleServerClientId == 'client_id here') {
        errorMessage =
            'Google Sign-In is not configured. Add the real Web OAuth client ID in AppConstants.googleServerClientId.';
        notifyListeners();
        return;
      }

      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.iOS &&
          AppConstants.googleIosClientId.trim().isEmpty) {
        errorMessage =
            'Google Sign-In for iOS is not configured. Add the iOS OAuth client ID in AppConstants.googleIosClientId.';
        notifyListeners();
        return;
      }

      await _ensureInitialized();

      if (!_isInitialized) {
        if (errorMessage.isEmpty) {
          errorMessage = 'Google Sign-In initialization failed.';
        }
        notifyListeners();
        return;
      }

      final GoogleSignInAccount account =
          await _googleSignIn.authenticate(scopeHint: _scopes);
      googleAccount = account;
      idToken = account.authentication.idToken;

      // In google_sign_in v7, authorizationForScopes returns null until scopes
      // are explicitly granted on iOS/Android, so fall back to authorizeScopes.
      auth = await account.authorizationClient.authorizationForScopes(_scopes) ??
          await account.authorizationClient.authorizeScopes(_scopes);

      notifyListeners();
    } catch (e) {
      if (e is GoogleSignInException &&
          e.code == GoogleSignInExceptionCode.canceled) {
        wasCanceled = true;
        errorMessage = '';
      } else {
        errorMessage = _errorMessageFromSignInException(e);
      }
      notifyListeners();
    }
  }

  String _errorMessageFromSignInException(dynamic e) {
    if (e is GoogleSignInException) {
      final String description = e.description ?? '';
      if (description.contains('28444')) {
        return 'Google Sign-In is not configured for this build. Verify SHA-1/SHA-256 for the active keystore in Firebase and keep AppConstants.googleServerClientId set to the Web OAuth client ID.';
      }

      return switch (e.code) {
        GoogleSignInExceptionCode.canceled => 'Sign in canceled',
        _ => 'GoogleSignInException ${e.code}: $description',
      };
    }
    return 'Google Sign-In error: $e';
  }

  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
      await _googleSignIn.disconnect();
    } catch (_) {
      // Ignore if no active Google session exists.
    } finally {
      googleAccount = null;
      auth = null;
      idToken = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authEventSub?.cancel();
    super.dispose();
  }
}
