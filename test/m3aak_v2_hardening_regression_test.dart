import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/common/basewidget/whatsapp_support_button_widget.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/repositories/zone_repository.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/services/zone_service.dart';
import 'package:kk_thotix_m3aak/helper/app_version_helper.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FnAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) handler;
  _FnAdapter(this.handler);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      handler(options);
  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('M3aak V2 Production Hardening Regression Tests', () {
    test('WhatsApp phone sanitizer handles Arabic-Indic numerals and +20 010...', () {
      expect(
        WhatsAppSupportButton.formatPhoneForWhatsApp('٠١٠١٨٢١٠٩١٣'),
        '201018210913',
      );
      expect(
        WhatsAppSupportButton.formatPhoneForWhatsApp('+20 01018210914'),
        '201018210914',
      );
      expect(
        WhatsAppSupportButton.formatPhoneForWhatsApp('00201018210915'),
        '201018210915',
      );
    });

    test('ZoneController invalidates deactivated persisted zone & re-syncs selectZone after clearCart', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AppConstants.selectedZoneId: '99',
        AppConstants.guestId: 'guest-99',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Dio dio = Dio();
      int selectCallCount = 0;

      dio.httpClientAdapter = _FnAdapter((RequestOptions options) {
        if (options.path.contains(AppConstants.zonesUri) &&
            !options.path.contains('select')) {
          return _jsonBody(<String, dynamic>{
            'status': true,
            'multi_zone_enabled': true,
            'default_zone_id': 1,
            'zones': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 1,
                'code': 'TALA',
                'name': 'تلا (المنوفية)',
                'is_active': true,
              },
              <String, dynamic>{
                'id': 2,
                'code': 'TANTA',
                'name': 'طنطا (الغربية)',
                'is_active': true,
              },
            ],
          });
        }
        if (options.path.contains(AppConstants.zoneSelectUri)) {
          selectCallCount++;
          return _jsonBody(<String, dynamic>{
            'status': true,
            'cart_compatible': selectCallCount > 1,
            'incompatible_items_count': selectCallCount == 1 ? 1 : 0,
            'zone': <String, dynamic>{
              'id': 2,
              'code': 'TANTA',
              'name': 'طنطا (الغربية)',
              'is_active': true,
            },
          });
        }
        if (options.path.contains(AppConstants.clearCartUri)) {
          return _jsonBody(<String, dynamic>{'status': true});
        }
        return _jsonBody(<String, dynamic>{'status': false}, status: 404);
      });

      final DioClient dioClient = DioClient(
        AppConstants.baseUrl,
        dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: prefs,
      );
      final ZoneController controller = ZoneController(
        zoneServiceInterface: ZoneService(
          zoneRepositoryInterface: ZoneRepository(dioClient: dioClient),
        ),
        dioClient: dioClient,
        sharedPreferences: prefs,
        onClearLocalCache: () async {},
      );

      // Concurrent fetchZones calls must deduplicate cleanly & invalidate deactivated zone 99
      final List<List<ZoneModel>> results = await Future.wait(<Future<List<ZoneModel>>>[
        controller.fetchZones(force: true),
        controller.fetchZones(force: true),
      ]);
      expect(results[0].length, 2);
      expect(results[1].length, 2);
      expect(controller.selectedZone, isNull);
      expect(prefs.getString(AppConstants.selectedZoneId), isNull);
      expect(dioClient.currentZoneId, isNull);

      // Selecting zone 2 with clearCartIfIncompatible=true must clear cart AND re-call /zones/select
      final ZoneSelectionResult res = await controller.selectZone(
        results[0][1],
        clearCartIfIncompatible: true,
        guestId: 'guest-99',
      );
      expect(res.success, isTrue, reason: 'error=${res.errorMessage}');
      expect(selectCallCount, 2);
      expect(dioClient.currentZoneId, '2');
    });

    test('Native configs enable tel/mailto/whatsapp queries & redact checkout password logs', () {
      final String infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist, contains('<string>tel</string>'));
      expect(infoPlist, contains('<string>mailto</string>'));
      expect(infoPlist, contains('<string>whatsapp</string>'));

      final String manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:scheme="mailto"'));
      expect(manifest, contains('android:allowBackup="false"'));

      final String checkoutRepo = File(
        'lib/features/checkout/domain/repositories/checkout_repository.dart',
      ).readAsStringSync();
      expect(checkoutRepo, contains("safeLog['password'] = '[REDACTED]'"));
      expect(checkoutRepo, isNot(contains('final error = e as DioException;')));

      final String dataSync =
          File('lib/data/reposotories/data_sync_repo.dart').readAsStringSync();
      expect(
        dataSync.indexOf('final String cacheKey = _cacheKey(uri);'),
        lessThan(dataSync.indexOf('final response = await dioClient.get(uri);')),
      );

      final String productRepo = File(
        'lib/features/product/domain/repositories/product_repository.dart',
      ).readAsStringSync();
      expect(
        productRepo,
        contains(r"'${AppConstants.findWhatYouNeed}?guest_id=1'"),
      );
    });

    test('ConfigModel parses database_mode & catalog_version and SplashController clears Drift cache on switch', () {
      final ConfigModel liveCfg = ConfigModel.fromJson(<String, dynamic>{
        'database_mode': 'live',
        'catalog_version': 4,
      });
      expect(liveCfg.databaseMode, 'live');
      expect(liveCfg.catalogVersion, 4);

      final ConfigModel sandboxCfg = ConfigModel.fromJson(<String, dynamic>{
        'database_mode': 'sandbox',
        'catalog_version': '5',
      });
      expect(sandboxCfg.databaseMode, 'sandbox');
      expect(sandboxCfg.catalogVersion, 5);

      final String splashSrc = File(
        'lib/features/splash/controllers/splash_controller.dart',
      ).readAsStringSync();
      expect(splashSrc, contains('await database.clearCacheResponses();'));
      expect(splashSrc, contains('parsedConfig.catalogVersion != previousCatalogVersion'));
    });

    test('AppVersionHelper evaluates real Android/iOS versions and respects status toggle', () {
      final UserAppVersionControl ctrl = UserAppVersionControl.fromJson(<String, dynamic>{
        'for_android': <String, dynamic>{
          'status': '1',
          'version': '1.0.5',
          'link': 'https://play.google.com/store/apps/details?id=com.thotix.kk.m3aak',
        },
        'for_ios': <String, dynamic>{
          'status': '1',
          'version': '2.0.3',
          'link': 'https://apps.apple.com/eg/app/id6757112372',
        },
      });

      // Exact matching versions must NOT trigger force update
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: ctrl,
          isAndroid: false,
          isIOS: true,
          installedVersion: '2.0.3',
        ),
        isFalse,
      );
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: ctrl,
          isAndroid: true,
          isIOS: false,
          installedVersion: '1.0.5+6',
        ),
        isFalse,
      );

      // Older installed versions MUST trigger force update when status == 1
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: ctrl,
          isAndroid: false,
          isIOS: true,
          installedVersion: '2.0.2',
        ),
        isTrue,
      );
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: ctrl,
          isAndroid: true,
          isIOS: false,
          installedVersion: '1.0.4',
        ),
        isTrue,
      );

      // Disabled toggle (status == 0 or null) must NEVER force update
      final UserAppVersionControl disabledCtrl = UserAppVersionControl.fromJson(<String, dynamic>{
        'for_android': <String, dynamic>{'status': 0, 'version': '9.9.9', 'link': null},
        'for_ios': <String, dynamic>{'status': null, 'version': '9.9.9', 'link': null},
      });
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: disabledCtrl,
          isAndroid: true,
          isIOS: false,
          installedVersion: '1.0.0',
        ),
        isFalse,
      );
      expect(
        AppVersionHelper.shouldForceUpdate(
          versionControl: disabledCtrl,
          isAndroid: false,
          isIOS: true,
          installedVersion: '1.0.0',
        ),
        isFalse,
      );

      // Verify SplashScreen uses runtime AppVersionHelper and ProductDetails wires scrollController & admin sellerId 0
      final String splashScreenSrc = File(
        'lib/features/splash/screens/splash_screen.dart',
      ).readAsStringSync();
      expect(splashScreenSrc, contains('AppVersionHelper.getInstalledVersion()'));
      expect(splashScreenSrc, contains('AppVersionHelper.shouldForceUpdate('));
      expect(splashScreenSrc, isNot(contains('AppConstants.appVersion')));

      final String productDetailsSrc = File(
        'lib/features/product_details/screens/product_details_screen.dart',
      ).readAsStringSync();
      expect(productDetailsSrc, contains('controller: _scrollController,'));
      expect(productDetailsSrc, contains("addedBy == 'admin'"));
    });
  });
}
