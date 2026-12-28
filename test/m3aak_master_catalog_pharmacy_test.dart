import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/auth/controllers/auth_controller.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/repositories/auth_repository.dart';
import 'package:kk_thotix_m3aak/features/auth/domain/services/auth_service.dart';
import 'package:kk_thotix_m3aak/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:kk_thotix_m3aak/features/checkout/widgets/checkout_pharmacy_selector_widget.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/repositories/partner_pharmacy_repository.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/services/partner_pharmacy_service.dart';
import 'package:kk_thotix_m3aak/features/product_details/controllers/product_details_controller.dart';
import 'package:kk_thotix_m3aak/features/product_details/domain/models/product_details_model.dart';
import 'package:kk_thotix_m3aak/features/product_details/domain/repositories/product_details_repository.dart';
import 'package:kk_thotix_m3aak/features/product_details/domain/services/product_details_service.dart';
import 'package:kk_thotix_m3aak/features/product_details/widgets/product_title_widget.dart';
import 'package:kk_thotix_m3aak/features/review/controllers/review_controller.dart';
import 'package:kk_thotix_m3aak/features/review/domain/repositories/review_repository.dart';
import 'package:kk_thotix_m3aak/features/review/domain/services/review_service.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/localization/app_localization.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/controllers/theme_controller.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = <RequestOptions>[];
  final ResponseBody Function(RequestOptions options) responder;

  _MockAdapter(this.responder);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

class _SyncAppLocalization extends AppLocalization {
  final Map<String, String> _values;

  _SyncAppLocalization(super.locale, this._values);

  @override
  String? translate(String? key) => _values[key] ?? key;
}

class _SyncAppLocalizationDelegate extends LocalizationsDelegate<AppLocalization> {
  const _SyncAppLocalizationDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ar';

  @override
  Future<AppLocalization> load(Locale locale) {
    final Map<String, dynamic> decoded = jsonDecode(
      File('assets/language/${locale.languageCode}.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final Map<String, String> mapped = decoded.map(
      (String k, dynamic v) => MapEntry<String, String>(k, v.toString()),
    );
    return SynchronousFuture<AppLocalization>(
      _SyncAppLocalization(locale, mapped),
    );
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _TestSplashController extends SplashController {
  final ConfigModel _testConfig;
  final CurrencyList _testCurrency;

  _TestSplashController(this._testConfig, this._testCurrency)
      : super(splashServiceInterface: null);

  @override
  ConfigModel? get configModel => _testConfig;

  @override
  CurrencyList? get myCurrency => _testCurrency;

  @override
  CurrencyList? get defaultCurrency => _testCurrency;
}

ResponseBody _jsonBody(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _matchCartPayload() => <String, dynamic>{
      'status': true,
      'zone': <String, dynamic>{
        'id': 1,
        'code': 'TALA',
        'name': 'تلا',
        'name_ar': 'تلا',
        'name_en': 'Tala',
        'is_active': true,
      },
      'cart_matched': true,
      'pharmacies': <dynamic>[
        <String, dynamic>{
          'id': 2,
          'shop_id': 2,
          'zone_id': 1,
          'name': 'Al-Shifa Pharmacy',
          'address': 'Al-Galaa St, Tala',
          'phone': '01001112233',
          'image': 'https://ma3ak.thotix.net/storage/shop/shifa.png',
          'slug': 'al-shifa-pharmacy',
          'inventory_mode': 'opt_out',
          'temporary_close': false,
          'vacation_status': false,
          'matches_all': true,
          'available_items_count': 3,
          'total_items_count': 3,
          'missing_items_count': 0,
          'missing_items': <dynamic>[],
        },
        <String, dynamic>{
          'id': 5,
          'shop_id': 5,
          'zone_id': 1,
          'name': 'El-Nour Pharmacy',
          'address': 'Station Square, Tala',
          'phone': '01004445566',
          'image': null,
          'slug': 'el-nour-pharmacy',
          'inventory_mode': 'opt_in',
          'temporary_close': false,
          'vacation_status': false,
          'matches_all': false,
          'available_items_count': 2,
          'total_items_count': 3,
          'missing_items_count': 1,
          'missing_items': <dynamic>[
            <String, dynamic>{
              'product_id': 10,
              'name': 'Panadol Extra',
              'requested_qty': 2,
              'available_stock': 0,
            },
          ],
        },
      ],
    };

Map<String, dynamic> _baseProductDetailsJson({
  dynamic zoneInStock,
  dynamic availablePharmaciesCount,
  bool includeZoneFields = true,
}) {
  final Map<String, dynamic> map = <String, dynamic>{
    'id': 101,
    'added_by': 'admin',
    'user_id': 1,
    'name': 'Panadol Extra 500mg',
    'slug': 'panadol-extra-500mg',
    'product_type': 'physical',
    'variant_product': 0,
    'attributes': <int>[],
    'published': 1,
    'unit_price': 45.0,
    'purchase_price': 35.0,
    'discount': 0.0,
    'discount_type': 'flat',
    'current_stock': 25,
    'minimum_order_qty': 1,
    'request_status': 1,
    'shipping_cost': 0.0,
    'reviews_count': 0,
    'average_review': '0',
  };
  if (includeZoneFields) {
    map['zone_in_stock'] = zoneInStock;
    map['available_pharmacies_count'] = availablePharmaciesCount;
  }
  return map;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PartnerPharmacyModel & Match-Cart JSON Parsing', () {
    test(
      'parses /api/v1/pharmacies/match-cart payload with matches_all, counts, inventory_mode, and missing_items',
      () {
        final PartnerPharmacyResponse parsed =
            PartnerPharmacyResponse.fromJson(_matchCartPayload());

        expect(parsed.status, isTrue);
        expect(parsed.cartMatched, isTrue);
        expect(parsed.zone?.id, 1);
        expect(parsed.pharmacies.length, 2);

        final PartnerPharmacyModel first = parsed.pharmacies[0];
        expect(first.id, 2);
        expect(first.shopId, 2);
        expect(first.zoneId, 1);
        expect(first.name, 'Al-Shifa Pharmacy');
        expect(first.inventoryMode, 'opt_out');
        expect(first.isOptOut, isTrue);
        expect(first.isOptIn, isFalse);
        expect(first.temporaryClose, isFalse);
        expect(first.vacationStatus, isFalse);
        expect(first.isClosed, isFalse);
        expect(first.matchesAll, isTrue);
        expect(first.hasAllCartItems, isTrue);
        expect(first.hasMissingItems, isFalse);
        expect(first.availableItemsCount, 3);
        expect(first.totalItemsCount, 3);
        expect(first.missingItemsCount, 0);
        expect(first.missingItems, isEmpty);

        final PartnerPharmacyModel second = parsed.pharmacies[1];
        expect(second.id, 5);
        expect(second.inventoryMode, 'opt_in');
        expect(second.isOptIn, isTrue);
        expect(second.matchesAll, isFalse);
        expect(second.hasAllCartItems, isFalse);
        expect(second.hasMissingItems, isTrue);
        expect(second.availableItemsCount, 2);
        expect(second.totalItemsCount, 3);
        expect(second.missingItemsCount, 1);
        expect(second.effectiveMissingCount, 1);
        expect(second.missingItems.length, 1);
        expect(second.missingItems.first.productId, 10);
        expect(second.missingItems.first.name, 'Panadol Extra');
        expect(second.missingItems.first.requestedQty, 2);
        expect(second.missingItems.first.availableStock, 0);
      },
    );

    test(
      'applies safe defaults when calling /api/v1/pharmacies without match_cart fields',
      () {
        final PartnerPharmacyResponse parsed = PartnerPharmacyResponse.fromJson(
          <String, dynamic>{
            'status': true,
            'pharmacies': <dynamic>[
              <String, dynamic>{
                'id': 9,
                'name': 'Central Care Pharmacy',
                'image_full_url': <String, dynamic>{
                  'path': 'https://ma3ak.thotix.net/storage/shop/care.png',
                },
              },
            ],
          },
        );

        expect(parsed.cartMatched, isFalse);
        expect(parsed.pharmacies.length, 1);
        final PartnerPharmacyModel p = parsed.pharmacies.first;
        expect(p.id, 9);
        expect(p.name, 'Central Care Pharmacy');
        expect(p.image, 'https://ma3ak.thotix.net/storage/shop/care.png');
        expect(p.inventoryMode, 'opt_out');
        expect(p.temporaryClose, isFalse);
        expect(p.vacationStatus, isFalse);
        expect(p.matchesAll, isTrue);
        expect(p.hasCartMatchData, isFalse);
        expect(p.hasAllCartItems, isFalse);
        expect(p.hasMissingItems, isFalse);
        expect(p.availableItemsCount, 0);
        expect(p.totalItemsCount, 0);
        expect(p.missingItemsCount, 0);
        expect(p.missingItems, isEmpty);
      },
    );

    test('parses HTTP 422 pharmacy_items_unavailable error payload accurately', () {
      final Response<dynamic> dio422 = Response<dynamic>(
        requestOptions: RequestOptions(path: AppConstants.orderPlaceUri),
        statusCode: 422,
        data: <String, dynamic>{
          'status': false,
          'code': 'pharmacy_items_unavailable',
          'message': 'Selected pharmacy cannot fulfill all items',
          'missing_items': <dynamic>[
            <String, dynamic>{
              'product_id': 10,
              'name': 'Panadol Extra',
              'requested_qty': 2,
              'available_stock': 0,
            },
            <String, dynamic>{
              'product_id': 22,
              'name': 'Augmentin 1g',
              'requested_qty': 1,
              'available_stock': 0,
            },
          ],
        },
      );
      final ApiResponseModel apiResp = ApiResponseModel.withError(
        'Selected pharmacy cannot fulfill all items',
        responseValue: dio422,
      );

      final PharmacyUnavailableError? parsed =
          PharmacyUnavailableError.fromApiResponse(apiResp);
      expect(parsed, isNotNull);
      expect(parsed!.code, PharmacyUnavailableError.errorCode);
      expect(parsed.missingItems.length, 2);
      expect(
        parsed.formattedMessage('Fallback'),
        contains('Panadol Extra, Augmentin 1g'),
      );

      // Non-matching status code returns null
      final ApiResponseModel otherErr = ApiResponseModel.withError(
        'Validation error',
        responseValue: Response<dynamic>(
          requestOptions: RequestOptions(path: AppConstants.orderPlaceUri),
          statusCode: 400,
          data: <String, dynamic>{'code': 'other_error'},
        ),
      );
      expect(PharmacyUnavailableError.fromApiResponse(otherErr), isNull);
    });
  });

  group('PartnerPharmacyController & Checkout Repository Contract', () {
    test(
      'getCheckoutMatchedPharmacies hits /api/v1/pharmacies/match-cart with guest_id & X-Zone-Id and manages selection',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.guestId: 'guest-55',
          AppConstants.selectedZoneId: '1',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final Dio dio = Dio();
        final _MockAdapter adapter = _MockAdapter((RequestOptions req) {
          if (req.path == AppConstants.matchCartPharmaciesUri) {
            return _jsonBody(_matchCartPayload());
          }
          if (req.path == AppConstants.pharmaciesUri) {
            return _jsonBody(<String, dynamic>{
              'status': true,
              'pharmacies': <dynamic>[
                <String, dynamic>{'id': 2, 'name': 'Al-Shifa Pharmacy'},
              ],
            });
          }
          return _jsonBody(<String, dynamic>{'status': true});
        });
        dio.httpClientAdapter = adapter;

        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );

        final PartnerPharmacyController controller = PartnerPharmacyController(
          partnerPharmacyServiceInterface: PartnerPharmacyService(
            partnerPharmacyRepositoryInterface: PartnerPharmacyRepository(
              dioClient: dioClient,
            ),
          ),
          sharedPreferences: prefs,
        );

        // Pre-select a pharmacy ID not in the active zone -> should reset on match-cart fetch
        controller.selectPharmacy(999);
        expect(controller.selectedPharmacyId, 999);

        final List<PartnerPharmacyModel> matched =
            await controller.getCheckoutMatchedPharmacies();
        expect(matched.length, 2);
        expect(matched.first.matchesAll, isTrue);
        expect(matched.last.matchesAll, isFalse);
        expect(controller.cartMatched, isTrue);
        expect(controller.selectedPharmacyId, isNull);

        final RequestOptions matchReq = adapter.requests.last;
        expect(matchReq.path, '/api/v1/pharmacies/match-cart');
        expect(matchReq.queryParameters['guest_id'], 'guest-55');
        expect(matchReq.headers[AppConstants.zoneHeaderKey], '1');

        // Select a valid pharmacy and verify clearZoneScopedData resets everything
        controller.selectPharmacy(5);
        expect(controller.selectedPharmacy?.id, 5);
        expect(controller.selectedPharmacy?.hasMissingItems, isTrue);
        expect(controller.firstAvailableFullMatch?.id, 2);

        controller.clearZoneScopedData();
        expect(controller.checkoutPharmacies, isEmpty);
        expect(controller.pharmacies, isEmpty);
        expect(controller.selectedPharmacyId, isNull);
      },
    );

    testWidgets(
      'CheckoutRepository forwards pharmacy_id on COD/Wallet/Digital and preserves HTTP 422 response',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.guestId: 'guest-9',
          AppConstants.selectedZoneId: '1',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final Dio dio = Dio();
        bool return422 = false;
        final _MockAdapter adapter = _MockAdapter((RequestOptions req) {
          if (return422) {
            return _jsonBody(
              <String, dynamic>{
                'status': false,
                'code': 'pharmacy_items_unavailable',
                'message': 'Item unavailable',
                'missing_items': <dynamic>[
                  <String, dynamic>{
                    'product_id': 10,
                    'name': 'Panadol Extra',
                    'requested_qty': 1,
                    'available_stock': 0,
                  },
                ],
              },
              statusCode: 422,
            );
          }
          return _jsonBody(<String, dynamic>{'status': true});
        });
        dio.httpClientAdapter = adapter;

        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final AuthController authController = AuthController(
          authServiceInterface: AuthService(
            authRepoInterface: AuthRepository(
              dioClient: dioClient,
              sharedPreferences: prefs,
            ),
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: authController,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              home: const Scaffold(body: SizedBox.shrink()),
            ),
          ),
        );

        final CheckoutRepository repo = CheckoutRepository(dioClient: dioClient);

        // COD with pharmacyId (runAsync so Dio's real Futures resolve cleanly inside testWidgets)
        await tester.runAsync(() async {
          await repo.cashOnDeliveryPlaceOrder(
            addressID: '12',
            couponCode: '',
            couponDiscountAmount: '0',
            billingAddressId: '12',
            orderNote: '',
            isCheckCreateAccount: false,
            password: '',
            pharmacyId: 7,
          );
          expect(adapter.requests.last.queryParameters['pharmacy_id'], 7);

          // Wallet with pharmacyId
          await repo.walletPaymentPlaceOrder(
            '12',
            '',
            '0',
            '12',
            '',
            false,
            '',
            pharmacyId: 7,
          );
          expect(adapter.requests.last.path, contains('pharmacy_id=7'));

          // Digital with pharmacyId
          await repo.digitalPaymentPlaceOrder(
            '',
            '1',
            '12',
            '12',
            '',
            '0',
            'paymob',
            false,
            '',
            pharmacyId: 7,
          );
          expect(
            (adapter.requests.last.data as Map<String, dynamic>)['pharmacy_id'],
            7,
          );

          // COD 422 preserves response for structured PharmacyUnavailableError parsing
          return422 = true;
          final ApiResponseModel resp422 = await repo.cashOnDeliveryPlaceOrder(
            addressID: '12',
            couponCode: '',
            couponDiscountAmount: '0',
            billingAddressId: '12',
            orderNote: '',
            isCheckCreateAccount: false,
            password: '',
            pharmacyId: 5,
          );
          final PharmacyUnavailableError? err =
              PharmacyUnavailableError.fromApiResponse(resp422);
          expect(err, isNotNull);
          expect(err!.missingItems.first.name, 'Panadol Extra');
        });
      },
    );
  });

  group('ProductDetailsModel Zone Availability Parsing', () {
    test('parses zone_in_stock and available_pharmacies_count safely across types', () {
      final ProductDetailsModel available = ProductDetailsModel.fromJson(
        _baseProductDetailsJson(
          zoneInStock: true,
          availablePharmaciesCount: 4,
        ),
      );
      expect(available.zoneInStock, isTrue);
      expect(available.availablePharmaciesCount, 4);

      final ProductDetailsModel unavailable = ProductDetailsModel.fromJson(
        _baseProductDetailsJson(
          zoneInStock: false,
          availablePharmaciesCount: 0,
        ),
      );
      expect(unavailable.zoneInStock, isFalse);
      expect(unavailable.availablePharmaciesCount, 0);

      final ProductDetailsModel coerced = ProductDetailsModel.fromJson(
        _baseProductDetailsJson(
          zoneInStock: 1,
          availablePharmaciesCount: '3',
        ),
      );
      expect(coerced.zoneInStock, isTrue);
      expect(coerced.availablePharmaciesCount, 3);

      // Backwards compatible when fields are omitted or null
      final ProductDetailsModel legacy = ProductDetailsModel.fromJson(
        _baseProductDetailsJson(includeZoneFields: false),
      );
      expect(legacy.zoneInStock, isNull);
      expect(legacy.availablePharmaciesCount, isNull);
    });
  });

  group('Localization JSON Integrity', () {
    test('en.json and ar.json are valid JSON and contain all new master-catalog & pharmacy keys', () {
      const List<String> keys = <String>[
        'fulfilling_pharmacy',
        'partner_pharmacies',
        'auto_assign_pharmacy',
        'auto_assign_pharmacy_hint',
        'all_items_available',
        'missing_items',
        'unavailable_items_label',
        'selected_pharmacy_missing_items_title',
        'selected_pharmacy_missing_items_desc',
        'switch_to_available_pharmacy',
        'unified_central_pricing',
        'select_for_checkout',
        'selected_for_checkout',
        'pharmacy_selected_for_checkout',
        'pharmacy_selection_cleared',
        'available_in_zone_pharmacy_one',
        'available_in_zone_pharmacy_two',
        'available_in_zone_pharmacies_few',
        'available_in_zone_pharmacies_many',
        'unavailable_in_your_zone',
        'pharmacy_items_unavailable_error',
        'closed_now',
      ];

      for (final String lang in <String>['en', 'ar']) {
        final Map<String, dynamic> decoded = jsonDecode(
          File('assets/language/$lang.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final String key in keys) {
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

  group('Checkout & Product Details Widget Tests', () {
    testWidgets(
      'CheckoutPharmacySelectorWidget displays availability badges, missing warning card, and switches to available pharmacy',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Map<String, dynamic> widgetPayload = _matchCartPayload();
        ((widgetPayload['pharmacies'] as List<dynamic>)[0]
            as Map<String, dynamic>)['image'] = null;

        final Dio dio = Dio()
          ..httpClientAdapter = _MockAdapter(
            (_) => _jsonBody(widgetPayload),
          );
        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final PartnerPharmacyController controller = PartnerPharmacyController(
          partnerPharmacyServiceInterface: PartnerPharmacyService(
            partnerPharmacyRepositoryInterface: PartnerPharmacyRepository(
              dioClient: dioClient,
            ),
          ),
          sharedPreferences: prefs,
        );
        await tester.runAsync(() => controller.getCheckoutMatchedPharmacies());

        await tester.pumpWidget(
          ChangeNotifierProvider<PartnerPharmacyController>.value(
            value: controller,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              locale: const Locale('en', 'US'),
              supportedLocales: const <Locale>[
                Locale('en', 'US'),
                Locale('ar', 'SA'),
              ],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                _SyncAppLocalizationDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CheckoutPharmacySelectorWidget(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Al-Shifa Pharmacy'), findsOneWidget);
        expect(find.text('El-Nour Pharmacy'), findsOneWidget);
        expect(find.textContaining('All items available (3/3)'), findsOneWidget);
        expect(find.textContaining('Missing items (2/3)'), findsOneWidget);
        expect(find.textContaining('Panadol Extra'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('checkout_pharmacy_missing_warning_card')),
          findsNothing,
        );

        // Select pharmacy with missing items -> warning card appears
        await tester.tap(find.text('El-Nour Pharmacy'));
        await tester.pumpAndSettle();
        expect(controller.selectedPharmacyId, 5);
        expect(
          find.byKey(const ValueKey<String>('checkout_pharmacy_missing_warning_card')),
          findsOneWidget,
        );

        // Tap quick switch button -> selects Al-Shifa (full match) & dismisses warning card
        final Finder switchBtn = find.byKey(
          const ValueKey<String>('checkout_switch_available_pharmacy_btn'),
        );
        await tester.ensureVisible(switchBtn);
        await tester.pumpAndSettle();
        await tester.tap(switchBtn);
        await tester.pumpAndSettle();
        expect(controller.selectedPharmacyId, 2);
        expect(
          find.byKey(const ValueKey<String>('checkout_pharmacy_missing_warning_card')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ProductTitleWidget shows green/amber Zone Availability chip when available_pharmacies_count is present and hides when null',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          Dio(),
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );

        final CurrencyList egp = CurrencyList(
          id: 1,
          name: 'EGP',
          symbol: 'EGP',
          code: 'EGP',
          exchangeRate: 1,
          status: true,
        );
        final SplashController splashController = _TestSplashController(
          ConfigModel(
            currencyList: <CurrencyList>[egp],
            systemDefaultCurrency: 1,
            currencySymbolPosition: 'right',
            decimalPointSettings: 2,
          ),
          egp,
        );

        final ProductDetailsController detailsController =
            ProductDetailsController(
          productDetailsServiceInterface: ProductDetailsService(
            productDetailsRepositoryInterface: ProductDetailsRepository(
              dioClient: dioClient,
            ),
          ),
        );
        final ReviewController reviewController = ReviewController(
          reviewServiceInterface: ReviewService(
            reviewRepositoryInterface: ReviewRepository(dioClient: dioClient),
          ),
        );
        final ThemeController themeController = ThemeController(
          sharedPreferences: prefs,
        );

        Widget buildHost(ProductDetailsModel model) {
          return MultiProvider(
            providers: [
              ChangeNotifierProvider<SplashController>.value(
                value: splashController,
              ),
              ChangeNotifierProvider<ProductDetailsController>.value(
                value: detailsController,
              ),
              ChangeNotifierProvider<ReviewController>.value(
                value: reviewController,
              ),
              ChangeNotifierProvider<ThemeController>.value(
                value: themeController,
              ),
            ],
            child: MaterialApp(
              navigatorKey: navigatorKey,
              locale: const Locale('en', 'US'),
              supportedLocales: const <Locale>[
                Locale('en', 'US'),
                Locale('ar', 'SA'),
              ],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                _SyncAppLocalizationDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ProductTitleWidget(
                    productModel: model,
                    averageRatting: '0',
                  ),
                ),
              ),
            ),
          );
        }

        // Case 1: In stock in 3 pharmacies -> green chip
        await tester.pumpWidget(
          buildHost(
            ProductDetailsModel.fromJson(
              _baseProductDetailsJson(
                zoneInStock: true,
                availablePharmaciesCount: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('zone_availability_in_stock_chip')),
          findsOneWidget,
        );
        expect(find.textContaining('3 pharmacies'), findsOneWidget);

        // Case 2: Out of stock in zone -> amber chip
        await tester.pumpWidget(
          buildHost(
            ProductDetailsModel.fromJson(
              _baseProductDetailsJson(
                zoneInStock: false,
                availablePharmaciesCount: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('zone_availability_out_of_stock_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('zone_availability_in_stock_chip')),
          findsNothing,
        );

        // Case 3: Null (legacy backend) -> neither chip shown
        await tester.pumpWidget(
          buildHost(
            ProductDetailsModel.fromJson(
              _baseProductDetailsJson(includeZoneFields: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('zone_availability_in_stock_chip')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('zone_availability_out_of_stock_chip')),
          findsNothing,
        );
      },
    );
  });
}
