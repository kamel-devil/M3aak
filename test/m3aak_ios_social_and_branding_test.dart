import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/services/auth_service_interface.dart';
import 'package:kk_thotix_m3aak/features/auth/widgets/social_login_widget.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/localization/app_localization.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/light_theme.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class _FakeAuthService implements AuthServiceInterface {
  String _cachedAppleEmail = '';

  @override
  Future<void> setAppleLoginEmail(String email) async {
    _cachedAppleEmail = email;
  }

  @override
  String getAppleLoginEmail() => _cachedAppleEmail;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSocialSplashController extends SplashController {
  final ConfigModel _cfg;
  _FakeSocialSplashController(this._cfg) : super(splashServiceInterface: null);

  @override
  ConfigModel? get configModel => _cfg;
}

class _SyncLoc extends AppLocalization {
  final Map<String, String> _values;
  _SyncLoc(super.locale, this._values);

  @override
  String? translate(String? key) => _values[key] ?? key;
}

class _SyncLocDelegate extends LocalizationsDelegate<AppLocalization> {
  const _SyncLocDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ar';

  @override
  Future<AppLocalization> load(Locale locale) {
    final Map<String, dynamic> decoded = jsonDecode(
      File('assets/language/${locale.languageCode}.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    return SynchronousFuture<AppLocalization>(
      _SyncLoc(
        locale,
        decoded.map((String k, dynamic v) => MapEntry<String, String>(k, '$v')),
      ),
    );
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

void main() {
  group('iOS Google & Apple Sign-In Native Configuration', () {
    test('Info.plist configures GIDClientID, GIDServerClientID and REVERSED_CLIENT_ID',
        () {
      final String infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      final String googlePlist =
          File('ios/Runner/GoogleService-Info.plist').readAsStringSync();

      const String iosClientId =
          '789170580509-fbqdkgk1aa2ofuh60hb5bgq9q9dl0slq.apps.googleusercontent.com';
      const String reversedClientId =
          'com.googleusercontent.apps.789170580509-fbqdkgk1aa2ofuh60hb5bgq9q9dl0slq';

      expect(googlePlist.contains(iosClientId), isTrue);
      expect(googlePlist.contains(reversedClientId), isTrue);
      expect(AppConstants.googleIosClientId, iosClientId);
      expect(infoPlist.contains('<key>GIDClientID</key>'), isTrue);
      expect(infoPlist.contains('<string>$iosClientId</string>'), isTrue);
      expect(infoPlist.contains('<key>GIDServerClientID</key>'), isTrue);
      expect(infoPlist.contains('<string>${AppConstants.googleServerClientId}</string>'), isTrue);
      expect(infoPlist.contains('<key>CFBundleURLSchemes</key>'), isTrue);
      expect(infoPlist.contains('<string>$reversedClientId</string>'), isTrue);
    });

    test('Runner.entitlements enables Sign in with Apple capability', () {
      final String entitlements =
          File('ios/Runner/Runner.entitlements').readAsStringSync();
      expect(
        entitlements.contains('<key>com.apple.developer.applesignin</key>'),
        isTrue,
      );
      expect(entitlements.contains('<string>Default</string>'), isTrue);
    });

    test('AuthController.onConfigurationAppleEmail recovers email from Apple JWT payload',
        () async {
      final AuthController auth = AuthController(
        authServiceInterface: _FakeAuthService(),
      );

      final String header = base64Url.encode(utf8.encode('{"alg":"RS256"}'));
      final String payload = base64Url.encode(
        utf8.encode('{"sub":"001234.abc","email":"user@privaterelay.appleid.com"}'),
      );
      final String fakeJwt = '$header.$payload.sig';

      final AuthorizationCredentialAppleID cred =
          AuthorizationCredentialAppleID(
        userIdentifier: '001234.abc',
        givenName: 'Ahmed',
        familyName: 'Ali',
        authorizationCode: 'auth_code_123',
        email: null,
        identityToken: fakeJwt,
        state: null,
      );

      final String recovered = await auth.onConfigurationAppleEmail(cred);
      expect(recovered, 'user@privaterelay.appleid.com');
    });
  });

  group('SocialLoginWidget Platform Visibility (iOS vs Android)', () {
    Widget buildSocialApp(ConfigModel config) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SplashController>.value(
            value: _FakeSocialSplashController(config),
          ),
          ChangeNotifierProvider<AuthController>.value(
            value: AuthController(authServiceInterface: _FakeAuthService()),
          ),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: const Locale('ar', 'EG'),
          theme: light(),
          supportedLocales: const <Locale>[
            Locale('en', 'US'),
            Locale('ar', 'EG'),
          ],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            _SyncLocDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const Scaffold(body: Center(child: SocialLoginWidget())),
        ),
      );
    }

    testWidgets('shows BOTH Google and Apple buttons on iOS with proper Arabic label',
        (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final ConfigModel cfg = ConfigModel(
          customerLogin: CustomerLogin(
            socialMediaLoginOptions: SocialMediaLoginOptions(
              google: 1,
              facebook: 0,
              apple: 0,
            ),
          ),
          socialLogin: <SocialLogin>[
            SocialLogin(loginMedium: 'google', status: true),
            SocialLogin(loginMedium: 'apple', status: true),
          ],
        );

        await tester.pumpWidget(buildSocialApp(cfg));
        await tester.pumpAndSettle();

        expect(find.text('جوجل'), findsOneWidget);
        expect(find.text('أبل'), findsOneWidget);
        expect(find.text('تفاحة'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('shows full-width Google only on Android (no Apple button)',
        (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        final ConfigModel cfg = ConfigModel(
          customerLogin: CustomerLogin(
            socialMediaLoginOptions: SocialMediaLoginOptions(
              google: 1,
              facebook: 0,
              apple: 1,
            ),
          ),
        );

        await tester.pumpWidget(buildSocialApp(cfg));
        await tester.pumpAndSettle();

        expect(find.text('تواصل مع جوجل'), findsOneWidget);
        expect(find.text('أبل'), findsNothing);
        expect(find.text('تواصل مع أبل'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('New M3aak Branding & Icon Assets Verification', () {
    test('all Flutter, Android, and iOS branding files exist and are non-empty',
        () {
      const List<String> requiredFiles = <String>[
        'assets/images/icon.png',
        'assets/images/logo.png',
        'assets/images/logo_splash.png',
        'assets/images/logo_with_name.png',
        'assets/images/logo_with_name_white.png',
        'assets/images/img_1.png',
        'android/app/src/main/res/drawable/splash.png',
        'android/app/src/main/res/drawable-xxhdpi/launch_logo.png',
        'android/app/src/main/res/drawable/notification_icon.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_background.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png',
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png',
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/Contents.json',
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png',
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png',
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png',
      ];

      for (final String path in requiredFiles) {
        final File f = File(path);
        expect(f.existsSync(), isTrue, reason: 'Missing branding file: $path');
        expect(f.lengthSync(), greaterThan(100),
            reason: 'Empty branding file: $path');
      }
    });

    test('ar.json translates apple as أبل instead of تفاحة', () {
      final Map<String, dynamic> ar =
          jsonDecode(File('assets/language/ar.json').readAsStringSync())
              as Map<String, dynamic>;
      expect(ar['apple'], 'أبل');
    });
  });
}
