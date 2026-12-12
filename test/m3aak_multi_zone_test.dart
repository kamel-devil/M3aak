import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/common/basewidget/whatsapp_support_button_widget.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/repositories/auth_repository.dart';
import 'package:kk_thotix_m3aak/features/banner/controllers/banner_controller.dart';
import 'package:kk_thotix_m3aak/features/banner/domain/models/banner_model.dart';
import 'package:kk_thotix_m3aak/features/prescription/domain/repositories/prescription_repository.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/repositories/zone_repository.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/services/zone_service.dart';
import 'package:kk_thotix_m3aak/features/zone/widgets/zone_cart_conflict_dialog.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockHttpAdapter implements HttpClientAdapter {
  final List<RequestOptions> recordedRequests = <RequestOptions>[];
  final ResponseBody Function(RequestOptions options) responder;

  _MockHttpAdapter(this.responder);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(options);
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _talaZoneJson({bool withCustomContact = true}) =>
    <String, dynamic>{
      'id': 1,
      'code': 'TALA',
      'name': 'تلا',
      'name_ar': 'تلا',
      'name_en': 'Tala',
      'slug': 'tala',
      'governorate': 'المنوفية',
      'governorate_ar': 'المنوفية',
      'governorate_en': 'Monufia',
      'center_lat': 30.6805,
      'center_lng': 30.9426,
      'is_default': true,
      'is_active': true,
      'pharmacies_count': 4,
      'contact': withCustomContact
          ? <String, dynamic>{
              'phone': '+201001112233',
              'whatsapp': '+201009998877',
              'email': 'tala@ma3ak.thotix.net',
              'address': 'شارع الجلاء، تلا',
              'address_ar': 'شارع الجلاء، تلا',
              'address_en': 'Al-Galaa St, Tala',
              'working_hours': 'يومياً 9 ص - 12 ص',
              'working_hours_ar': 'يومياً 9 ص - 12 ص',
              'working_hours_en': 'Daily 9 AM - 12 AM',
              'support_note': 'توصيل خلال 30 دقيقة داخل تلا',
              'has_custom_contact': true,
            }
          : <String, dynamic>{
              'phone': null,
              'whatsapp': null,
              'email': null,
              'address': null,
              'address_ar': null,
              'address_en': null,
              'working_hours': null,
              'working_hours_ar': null,
              'working_hours_en': null,
              'support_note': null,
              'has_custom_contact': false,
            },
    };

Map<String, dynamic> _shibinZoneJson() => <String, dynamic>{
      'id': 2,
      'code': 'SHIBIN',
      'name': 'شبين الكوم',
      'name_ar': 'شبين الكوم',
      'name_en': 'Shibin El-Kom',
      'slug': 'shibin-el-kom',
      'governorate': 'المنوفية',
      'governorate_ar': 'المنوفية',
      'governorate_en': 'Monufia',
      'center_lat': 30.5586,
      'center_lng': 31.0108,
      'is_default': false,
      'is_active': true,
      'pharmacies_count': 7,
      'contact': <String, dynamic>{
        'phone': '01122334455',
        'whatsapp': null,
        'email': 'shibin@ma3ak.thotix.net',
        'address_ar': 'شارع جمال عبد الناصر، شبين الكوم',
        'address_en': 'Gamal Abdel Nasser St, Shibin El-Kom',
        'working_hours_ar': '24 ساعة',
        'working_hours_en': '24/7',
        'has_custom_contact': true,
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multi-Zone AppConstants & Staging v2 Contract', () {
    test(
      'AppConstants.baseUrl points to Staging v2 on feat/multi-zone and defines valid zone URIs',
      () {
        expect(
          AppConstants.baseUrl,
          'https://ma3ak-v2.191.215.45.250.sslip.io',
        );
        expect(AppConstants.baseUrl.startsWith('https://'), isTrue);
        expect(AppConstants.zonesUri, '/api/v1/zones');
        expect(AppConstants.zoneDetectUri, '/api/v1/zones/detect');
        expect(AppConstants.zoneSelectUri, '/api/v1/zones/select');
        expect(AppConstants.clearCartUri, '/api/v1/cart/remove-all');
        expect(AppConstants.zoneHeaderKey, 'X-Zone-Id');
        expect(AppConstants.selectedZoneId, 'selected_zone_id');
        expect(AppConstants.selectedZoneJson, 'selected_zone_json');
      },
    );

    test('Arabic and English language JSONs contain all new zone & zone-contact keys', () {
      const List<String> requiredKeys = <String>[
        'delivery_zone',
        'select_delivery_zone',
        'detect_my_location_gps',
        'area_not_covered_yet',
        'nearest_available_zones',
        'cart_conflict_title',
        'remove_items_and_switch_to',
        'stay_in_zone',
        'zone_contact_info_title',
        'other_m3aak_branches_zones',
        'working_hours',
      ];

      for (final String lang in <String>['ar', 'en']) {
        final Map<String, dynamic> decoded = jsonDecode(
          File('assets/language/$lang.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final String key in requiredKeys) {
          expect(decoded[key], isNotNull, reason: 'Missing "$key" in $lang.json');
          expect(
            decoded[key].toString().trim(),
            isNotEmpty,
            reason: 'Empty "$key" in $lang.json',
          );
        }
      }
    });
  });

  group('ZoneModel, ZoneContactModel & ConfigModel JSON Parsing', () {
    test('parses ZoneModel & ZoneContactModel with Arabic/English localization and fallbacks', () {
      final ZoneModel tala = ZoneModel.fromJson(_talaZoneJson());

      expect(tala.id, 1);
      expect(tala.code, 'TALA');
      expect(tala.localizedName(true), 'تلا');
      expect(tala.localizedName(false), 'Tala');
      expect(tala.localizedGovernorate(true), 'المنوفية');
      expect(tala.localizedGovernorate(false), 'Monufia');
      expect(tala.localizedAddress(true), 'شارع الجلاء، تلا');
      expect(tala.localizedAddress(false), 'Al-Galaa St, Tala');
      expect(tala.localizedWorkingHours(true), 'يومياً 9 ص - 12 ص');
      expect(tala.localizedWorkingHours(false), 'Daily 9 AM - 12 AM');
      expect(tala.pharmaciesCount, 4);
      expect(tala.isDefault, isTrue);
      expect(tala.isActive, isTrue);
      expect(tala.contact?.phone, '+201001112233');
      expect(tala.contact?.whatsapp, '+201009998877');
      expect(tala.contact?.effectiveWhatsApp, '+201009998877');
      expect(tala.contact?.hasCustomContact, isTrue);

      // Phone-only zone falls back to phone for effectiveWhatsApp
      final ZoneModel shibin = ZoneModel.fromJson(_shibinZoneJson());
      expect(shibin.contact?.whatsapp, isNull);
      expect(shibin.contact?.effectiveWhatsApp, '01122334455');
      expect(shibin.contact?.effectivePhone, '01122334455');

      // Empty contact fields parse cleanly without crash
      final ZoneModel emptyContact =
          ZoneModel.fromJson(_talaZoneJson(withCustomContact: false));
      expect(emptyContact.contact?.phone, isNull);
      expect(emptyContact.contact?.whatsapp, isNull);
      expect(emptyContact.contact?.email, isNull);
      expect(emptyContact.localizedAddress(true), isNull);
      expect(emptyContact.localizedWorkingHours(false), isNull);
      expect(emptyContact.contact?.hasAnyContact, isFalse);
    });

    test('parses ZoneDetectResponse covered & uncovered with nearest_zones wrappers', () {
      final ZoneDetectResponse uncovered = ZoneDetectResponse.fromJson(
        <String, dynamic>{
          'status': true,
          'covered': false,
          'matched_by': null,
          'zone': null,
          'nearest_zones': <dynamic>[
            <String, dynamic>{
              'zone': _talaZoneJson(),
              'distance_km': 14.5,
            },
            _shibinZoneJson(),
          ],
        },
      );

      expect(uncovered.status, isTrue);
      expect(uncovered.covered, isFalse);
      expect(uncovered.zone, isNull);
      expect(uncovered.nearestZones.length, 2);
      expect(uncovered.nearestZones.first.id, 1);
      expect(uncovered.nearestZones.first.distanceKm, 14.5);
      expect(uncovered.nearestZones.last.id, 2);
    });

    test('ConfigModel parses additive multi_zone_enabled, zones_count & current_zone', () {
      final ConfigModel config = ConfigModel.fromJson(<String, dynamic>{
        'company_phone': '+201000000000',
        'company_email': 'support@ma3ak.thotix.net',
        'unit': <String>['box'],
        'multi_zone_enabled': true,
        'zones_count': 3,
        'current_zone': _talaZoneJson(),
      });

      expect(config.multiZoneEnabled, isTrue);
      expect(config.zonesCount, 3);
      expect(config.currentZone, isNotNull);
      expect(config.currentZone?.id, 1);
      expect(config.currentZone?.localizedName(false), 'Tala');
      expect(config.currentZone?.contact?.whatsapp, '+201009998877');
    });
  });

  group('ZoneController Persistence, X-Zone-Id, Cache Isolation & Contact Fallback', () {
    test(
      'restores persisted zone on startup, survives logout, and sends X-Zone-Id on Prescription requests',
      () async {
        final ZoneModel savedZone = ZoneModel.fromJson(_talaZoneJson());
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.userLoginToken: 'active-token-abc',
          AppConstants.selectedZoneId: '1',
          AppConstants.selectedZoneJson: jsonEncode(savedZone.toJson()),
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Dio dio = Dio();
        final _MockHttpAdapter adapter = _MockHttpAdapter(
          (_) => _jsonResponse(<String, dynamic>{'status': true}),
        );
        dio.httpClientAdapter = adapter;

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

        // Immediately restored on startup
        expect(controller.hasSelectedZone, isTrue);
        expect(controller.selectedZone?.id, 1);
        expect(dioClient.currentZoneId, '1');
        expect(dioClient.dio!.options.headers[AppConstants.zoneHeaderKey], '1');

        // Logout MUST NOT wipe selected zone or X-Zone-Id header
        final AuthRepository authRepo = AuthRepository(
          dioClient: dioClient,
          sharedPreferences: prefs,
        );
        await authRepo.clearSharedData();
        expect(prefs.getString(AppConstants.userLoginToken), isNull);
        expect(prefs.getString(AppConstants.selectedZoneId), '1');
        expect(prefs.getString(AppConstants.selectedZoneJson), isNotNull);
        expect(dioClient.currentZoneId, '1');
        expect(dioClient.dio!.options.headers[AppConstants.zoneHeaderKey], '1');

        // Prescription list request carries X-Zone-Id
        final PrescriptionRepository rxRepo =
            PrescriptionRepository(dioClient: dioClient);
        await rxRepo.getList(1);
        expect(
          adapter.recordedRequests.last.headers[AppConstants.zoneHeaderKey],
          '1',
        );
      },
    );

    test(
      'handles cart conflict guard, clears cart on confirmation, updates X-Zone-Id, and clears local cache & banners',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.guestId: 'guest-77',
          AppConstants.selectedZoneId: '1',
          AppConstants.selectedZoneJson: jsonEncode(_talaZoneJson()),
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        bool cartClearedOnServer = false;
        int localCacheClearCalls = 0;

        final Dio dio = Dio();
        final _MockHttpAdapter adapter = _MockHttpAdapter((RequestOptions req) {
          if (req.path == AppConstants.zoneSelectUri) {
            return _jsonResponse(<String, dynamic>{
              'status': true,
              'zone': _shibinZoneJson(),
              'cart_compatible': cartClearedOnServer,
              'incompatible_items_count': cartClearedOnServer ? 0 : 2,
              'incompatible_items': cartClearedOnServer
                  ? <dynamic>[]
                  : <dynamic>[
                      <String, dynamic>{'id': 10, 'name': 'Panadol Extra'},
                      <String, dynamic>{'id': 11, 'name': 'Augmentin 1g'},
                    ],
            });
          }
          if (req.path == AppConstants.clearCartUri && req.method == 'DELETE') {
            cartClearedOnServer = true;
            return _jsonResponse(<String, dynamic>{
              'status': true,
              'message': 'Cart cleared',
            });
          }
          return _jsonResponse(<String, dynamic>{'status': true});
        });
        dio.httpClientAdapter = adapter;

        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final BannerController bannerCtrl =
            BannerController(bannerServiceInterface: null);
        bannerCtrl.mainSectionBanner = BannerModel(id: 9);
        bannerCtrl.sideBarBanner = BannerModel(id: 10);

        final SearchProductController searchCtrl =
            SearchProductController(searchProductServiceInterface: null);
        searchCtrl.searchController.text = 'panadol';

        final ZoneController zoneController = ZoneController(
          zoneServiceInterface: ZoneService(
            zoneRepositoryInterface: ZoneRepository(dioClient: dioClient),
          ),
          dioClient: dioClient,
          sharedPreferences: prefs,
          onClearLocalCache: () async {
            localCacheClearCalls++;
          },
          onZoneChanged: (_) async {
            bannerCtrl.clearBanners(notify: false);
            searchCtrl.cleanSearchProduct(notify: false);
          },
        );
        addTearDown(searchCtrl.dispose);

        final ZoneModel shibin = ZoneModel.fromJson(_shibinZoneJson());

        // Step 1: Without clearCartIfIncompatible -> blocked for confirmation
        final ZoneSelectionResult conflictRes =
            await zoneController.selectZone(shibin);
        expect(conflictRes.success, isFalse);
        expect(conflictRes.requiresCartClearConfirmation, isTrue);
        expect(conflictRes.incompatibleItemsCount, 2);
        expect(conflictRes.incompatibleItems.first.name, 'Panadol Extra');
        // Zone & cache must NOT have changed yet
        expect(zoneController.selectedZone?.id, 1);
        expect(dioClient.currentZoneId, '1');
        expect(localCacheClearCalls, 0);
        expect(bannerCtrl.mainSectionBanner, isNotNull);

        // Step 2: Confirm clearing incompatible cart -> clears cart, updates header, clears cache & banners
        final ZoneSelectionResult switchedRes = await zoneController.selectZone(
          shibin,
          clearCartIfIncompatible: true,
        );
        expect(switchedRes.success, isTrue);
        expect(switchedRes.targetZone?.id, 2);
        expect(cartClearedOnServer, isTrue);
        expect(zoneController.selectedZone?.id, 2);
        expect(dioClient.currentZoneId, '2');
        expect(dioClient.dio!.options.headers[AppConstants.zoneHeaderKey], '2');
        expect(prefs.getString(AppConstants.selectedZoneId), '2');
        expect(localCacheClearCalls, 1);
        expect(bannerCtrl.mainSectionBanner, isNull);
        expect(bannerCtrl.sideBarBanner, isNull);
        expect(searchCtrl.searchController.text, isEmpty);

        // Verify DELETE /api/v1/cart/remove-all carried guest_id
        final RequestOptions deleteReq = adapter.recordedRequests.firstWhere(
          (RequestOptions r) => r.path == AppConstants.clearCartUri,
        );
        expect(deleteReq.method, 'DELETE');
        expect(deleteReq.queryParameters['guest_id'], 'guest-77');
      },
    );

    test(
      'detectZoneByGps calls /api/v1/zones/detect and handles covered vs uncovered results',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        bool returnCovered = true;
        final Dio dio = Dio();
        dio.httpClientAdapter = _MockHttpAdapter((RequestOptions req) {
          if (req.path == AppConstants.zoneDetectUri) {
            if (returnCovered) {
              return _jsonResponse(<String, dynamic>{
                'status': true,
                'covered': true,
                'matched_by': 'polygon',
                'zone': _talaZoneJson(),
                'nearest_zones': <dynamic>[],
              });
            }
            return _jsonResponse(<String, dynamic>{
              'status': true,
              'covered': false,
              'matched_by': null,
              'zone': null,
              'nearest_zones': <dynamic>[_talaZoneJson()],
            });
          }
          return _jsonResponse(<String, dynamic>{'status': true});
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
          positionFetcher: () async => (lat: 30.6805, lng: 30.9426),
        );

        final ZoneDetectResponse? covered = await controller.detectZoneByGps();
        expect(covered?.covered, isTrue);
        expect(covered?.matchedBy, 'polygon');
        expect(covered?.zone?.id, 1);
        expect(controller.gpsStatus, GpsDetectStatus.covered);

        returnCovered = false;
        final ZoneDetectResponse? uncovered = await controller.detectZoneByGps();
        expect(uncovered?.covered, isFalse);
        expect(uncovered?.nearestZones.length, 1);
        expect(controller.gpsStatus, GpsDetectStatus.uncovered);
      },
    );

    test(
      'Per-zone contact info overrides global ConfigModel phone/WhatsApp/email and falls back when empty',
      () async {
        final ZoneModel customContactZone = ZoneModel.fromJson(_talaZoneJson());
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.selectedZoneId: '1',
          AppConstants.selectedZoneJson: jsonEncode(customContactZone.toJson()),
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final ZoneController controller = ZoneController(
          zoneServiceInterface: ZoneService(
            zoneRepositoryInterface: ZoneRepository(dioClient: dioClient),
          ),
          dioClient: dioClient,
          sharedPreferences: prefs,
        );

        final ConfigModel globalConfig = ConfigModel(
          companyPhone: '+201000000001',
          companyEmail: 'global@ma3ak.thotix.net',
        );
        controller.hydrateFromConfig(globalConfig);

        // Zone custom contact takes priority over global config
        expect(controller.activeContactPhone, '+201001112233');
        expect(controller.activeContactWhatsApp, '+201009998877');
        expect(controller.activeContactEmail, 'tala@ma3ak.thotix.net');
        expect(controller.activeContactAddress(true), 'شارع الجلاء، تلا');
        expect(controller.activeContactAddress(false), 'Al-Galaa St, Tala');
        expect(controller.activeWorkingHours(true), 'يومياً 9 ص - 12 ص');
        expect(controller.activeWorkingHours(false), 'Daily 9 AM - 12 AM');

        expect(
          WhatsAppSupportButton.resolveEffectivePhone(
            zoneController: controller,
            explicitPhone: globalConfig.companyPhone,
            fallbackCompanyPhone: globalConfig.companyPhone,
          ),
          '+201009998877',
        );

        // When zone has NO custom contact, falls back cleanly to ConfigModel
        final ZoneModel emptyZone =
            ZoneModel.fromJson(_talaZoneJson(withCustomContact: false));
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.selectedZoneId: '1',
          AppConstants.selectedZoneJson: jsonEncode(emptyZone.toJson()),
        });
        final SharedPreferences emptyPrefs =
            await SharedPreferences.getInstance();
        final ZoneController fallbackController = ZoneController(
          zoneServiceInterface: ZoneService(
            zoneRepositoryInterface: ZoneRepository(
              dioClient: DioClient(
                AppConstants.baseUrl,
                Dio(),
                loggingInterceptor: LoggingInterceptor(),
                sharedPreferences: emptyPrefs,
              ),
            ),
          ),
          dioClient: DioClient(
            AppConstants.baseUrl,
            Dio(),
            loggingInterceptor: LoggingInterceptor(),
            sharedPreferences: emptyPrefs,
          ),
          sharedPreferences: emptyPrefs,
        );
        fallbackController.hydrateFromConfig(globalConfig);

        expect(fallbackController.activeContactPhone, '+201000000001');
        expect(fallbackController.activeContactWhatsApp, '+201000000001');
        expect(fallbackController.activeContactEmail, 'global@ma3ak.thotix.net');
        expect(fallbackController.activeContactAddress(true), isNull);
        expect(
          WhatsAppSupportButton.resolveEffectivePhone(
            zoneController: fallbackController,
            fallbackCompanyPhone: globalConfig.companyPhone,
          ),
          '+201000000001',
        );
      },
    );
  });

  group('Multi-Zone Widget Tests', () {
    testWidgets(
      'ZoneCartConflictDialog renders Arabic labels and returns true/false on confirm/stay',
      (WidgetTester tester) async {
        bool? dialogResult;
        final ZoneModel tala = ZoneModel.fromJson(_talaZoneJson());
        final ZoneModel shibin = ZoneModel.fromJson(_shibinZoneJson());

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            builder: (BuildContext context, Widget? child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
            home: Builder(
              builder: (BuildContext context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      dialogResult = await showZoneCartConflictDialog(
                        context,
                        targetZone: shibin,
                        currentZone: tala,
                        incompatibleItemsCount: 2,
                        incompatibleItems: const <ZoneIncompatibleCartItem>[
                          ZoneIncompatibleCartItem(name: 'Panadol Extra'),
                        ],
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        expect(find.textContaining('شبين الكوم'), findsOneWidget);
        expect(find.textContaining('تلا'), findsOneWidget);
        expect(find.textContaining('Panadol Extra'), findsOneWidget);

        await tester.tap(find.textContaining('شبين الكوم'));
        await tester.pumpAndSettle();
        expect(dialogResult, isTrue);

        // Open again and tap "Stay in Tala" -> returns false
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('تلا'));
        await tester.pumpAndSettle();
        expect(dialogResult, isFalse);
      },
    );

    testWidgets(
      'WhatsAppSupportButton renders when ZoneController provides WhatsApp even without explicit phoneNumber',
      (WidgetTester tester) async {
        final ZoneModel tala = ZoneModel.fromJson(_talaZoneJson());
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.selectedZoneId: '1',
          AppConstants.selectedZoneJson: jsonEncode(tala.toJson()),
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final ZoneController zoneController = ZoneController(
          zoneServiceInterface: ZoneService(
            zoneRepositoryInterface: ZoneRepository(dioClient: dioClient),
          ),
          dioClient: dioClient,
          sharedPreferences: prefs,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<ZoneController>.value(
            value: zoneController,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              home: const Scaffold(
                body: WhatsAppSupportButton(compact: true),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WhatsAppLogo), findsOneWidget);
      },
    );
  });
}
