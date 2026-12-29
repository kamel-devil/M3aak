import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/features/checkout/widgets/checkout_pharmacy_selector_widget.dart';
import 'package:kk_thotix_m3aak/features/order/domain/models/order_model.dart';
import 'package:kk_thotix_m3aak/features/order_details/controllers/order_details_controller.dart';
import 'package:kk_thotix_m3aak/features/order_details/domain/repositories/order_details_repository.dart';
import 'package:kk_thotix_m3aak/features/order_details/domain/services/order_details_service.dart';
import 'package:kk_thotix_m3aak/features/order_details/widgets/emergency_reroute_approval_card.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/repositories/partner_pharmacy_repository.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/services/partner_pharmacy_service.dart';
import 'package:kk_thotix_m3aak/features/zone/controllers/zone_controller.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/sub_zone_model.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/repositories/zone_repository.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/services/zone_service.dart';
import 'package:kk_thotix_m3aak/localization/app_localization.dart';
import 'package:kk_thotix_m3aak/main.dart';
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

class _SyncAppLocalizationDelegate
    extends LocalizationsDelegate<AppLocalization> {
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

ResponseBody _jsonBody(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _sprint1MatchCartPayload() => <String, dynamic>{
      'status': true,
      'cart_matched': true,
      'zone': <String, dynamic>{
        'id': 1,
        'code': 'TALA',
        'name': 'تلا',
        'name_ar': 'تلا',
        'name_en': 'Tala',
        'is_active': true,
      },
      'pharmacies': <dynamic>[
        // Closed pharmacy with matches_all == true (must be skipped by 1-tap switch)
        <String, dynamic>{
          'id': 1,
          'shop_id': 1,
          'zone_id': 1,
          'sub_zone_id': 10,
          'sub_zone_name': 'Central Tala',
          'name': 'Closed Hub Pharmacy',
          'temporary_close': true,
          'vacation_status': false,
          'matches_all': true,
          'available_items_count': 3,
          'total_items_count': 3,
          'missing_items_count': 0,
          'missing_items': <dynamic>[],
        },
        // Open full-match local pharmacy with free local delivery, custom prices, Rx + Cold Chain
        <String, dynamic>{
          'id': 2,
          'shop_id': 2,
          'zone_id': 1,
          'sub_zone_id': 10,
          'sub_zone_name': 'Central Tala',
          'name': 'Al-Shifa Pharmacy',
          'address': 'Al-Galaa St, Tala',
          'temporary_close': false,
          'vacation_status': false,
          'matches_all': true,
          'available_items_count': 3,
          'total_items_count': 3,
          'missing_items_count': 0,
          'missing_items': <dynamic>[],
          'estimated_cart_subtotal': 320.5,
          'has_custom_prices': true,
          'has_prescription_items': true,
          'has_cold_chain_items': true,
          'delivery_tier': 'local',
          'delivery_distance_km': 1.2,
          'base_delivery_fee': 15,
          'delivery_fee': 0,
          'delivery_fee_delta': 0,
          'delivery_subsidy': 15,
          'free_delivery_applied': true,
          'free_delivery_min_order': 250,
          'estimated_minutes': '15-20',
        },
        // Open partial-stock neighbor pharmacy with surcharge delta & ETA
        <String, dynamic>{
          'id': 5,
          'shop_id': 5,
          'zone_id': 1,
          'sub_zone_id': 11,
          'sub_zone_name': 'Babil',
          'name': 'El-Nour Pharmacy',
          'address': 'Main Road, Babil',
          'temporary_close': false,
          'vacation_status': false,
          'matches_all': false,
          'available_items_count': 2,
          'total_items_count': 3,
          'missing_items_count': 1,
          'missing_items': <dynamic>[
            <String, dynamic>{
              'product_id': 10,
              'name': 'Insulin Lantus',
              'requested_qty': 1,
              'available_stock': 0,
            },
          ],
          'estimated_cart_subtotal': 285.0,
          'has_custom_prices': false,
          'has_prescription_items': false,
          'has_cold_chain_items': false,
          'delivery_tier': 'neighbor',
          'delivery_distance_km': 5.8,
          'base_delivery_fee': 15,
          'delivery_fee': 30,
          'delivery_fee_delta': 15,
          'delivery_subsidy': 5,
          'free_delivery_applied': false,
          'free_delivery_min_order': 300,
          'estimated_minutes': '30-45',
        },
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sprint 1 PartnerPharmacyModel & Match-Cart Query Params', () {
    test(
      'parses all new Sprint 1 pricing, sub-zone, Rx/cold-chain fields and preserves backward-compatible defaults',
      () {
        final PartnerPharmacyResponse resp =
            PartnerPharmacyResponse.fromJson(_sprint1MatchCartPayload());
        expect(resp.pharmacies.length, 3);

        final PartnerPharmacyModel shifa = resp.pharmacies[1];
        expect(shifa.subZoneId, 10);
        expect(shifa.subZoneName, 'Central Tala');
        expect(shifa.estimatedCartSubtotal, 320.5);
        expect(shifa.hasCustomPrices, isTrue);
        expect(shifa.hasPrescriptionItems, isTrue);
        expect(shifa.hasColdChainItems, isTrue);
        expect(shifa.deliveryTier, 'local');
        expect(shifa.deliveryDistanceKm, 1.2);
        expect(shifa.baseDeliveryFee, 15.0);
        expect(shifa.deliveryFee, 0.0);
        expect(shifa.deliveryFeeDelta, 0.0);
        expect(shifa.deliverySubsidy, 15.0);
        expect(shifa.freeDeliveryApplied, isTrue);
        expect(shifa.freeDeliveryMinOrder, 250.0);
        expect(shifa.estimatedMinutes, '15-20');
        expect(shifa.isFreeLocalDelivery, isTrue);

        // Round-trip serialization preserves all Sprint 1 fields
        final PartnerPharmacyModel roundTrip =
            PartnerPharmacyModel.fromJson(shifa.toJson());
        expect(roundTrip.subZoneId, 10);
        expect(roundTrip.subZoneName, 'Central Tala');
        expect(roundTrip.estimatedCartSubtotal, 320.5);
        expect(roundTrip.hasCustomPrices, isTrue);
        expect(roundTrip.hasPrescriptionItems, isTrue);
        expect(roundTrip.hasColdChainItems, isTrue);
        expect(roundTrip.deliveryTier, 'local');
        expect(roundTrip.deliveryFee, 0.0);
        expect(roundTrip.freeDeliveryApplied, isTrue);
        expect(roundTrip.estimatedMinutes, '15-20');

        // Backward compatibility when Sprint 1 fields are omitted
        final PartnerPharmacyModel legacy = PartnerPharmacyModel.fromJson(
          <String, dynamic>{'id': 99, 'name': 'Legacy Pharmacy'},
        );
        expect(legacy.subZoneId, isNull);
        expect(legacy.subZoneName, isNull);
        expect(legacy.estimatedCartSubtotal, isNull);
        expect(legacy.hasCustomPrices, isFalse);
        expect(legacy.hasPrescriptionItems, isFalse);
        expect(legacy.hasColdChainItems, isFalse);
        expect(legacy.deliveryTier, isNull);
        expect(legacy.deliveryDistanceKm, isNull);
        expect(legacy.baseDeliveryFee, isNull);
        expect(legacy.deliveryFee, isNull);
        expect(legacy.deliveryFeeDelta, isNull);
        expect(legacy.deliverySubsidy, isNull);
        expect(legacy.freeDeliveryApplied, isFalse);
        expect(legacy.freeDeliveryMinOrder, isNull);
        expect(legacy.estimatedMinutes, isNull);
        expect(legacy.isFreeLocalDelivery, isFalse);
      },
    );

    test(
      'getCheckoutMatchedPharmacies forwards address_id, sub_zone_id, lat, lng query params',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.userLoginToken: 'bearer-token-123',
          AppConstants.selectedZoneId: '1',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final Dio dio = Dio();
        final _MockAdapter adapter = _MockAdapter(
          (_) => _jsonBody(_sprint1MatchCartPayload()),
        );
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

        await controller.getCheckoutMatchedPharmacies(
          addressId: 42,
          subZoneId: 10,
          lat: 30.6805,
          lng: 30.9426,
        );

        final RequestOptions req = adapter.requests.last;
        expect(req.path, AppConstants.matchCartPharmaciesUri);
        expect(req.queryParameters['address_id'], 42);
        expect(req.queryParameters['sub_zone_id'], 10);
        expect(req.queryParameters['lat'], 30.6805);
        expect(req.queryParameters['lng'], 30.9426);
        expect(req.queryParameters.containsKey('guest_id'), isFalse);
      },
    );
  });

  group('SubZoneModel & ZoneController.getZoneSubZones', () {
    test('parses SubZoneModel fields & localized names accurately', () {
      final ZoneSubZonesResponse resp = ZoneSubZonesResponse.fromJson(
        <String, dynamic>{
          'status': true,
          'zone': <String, dynamic>{
            'id': 1,
            'code': 'TALA',
            'name': 'تلا',
            'name_ar': 'تلا',
            'name_en': 'Tala',
          },
          'sub_zones': <dynamic>[
            <String, dynamic>{
              'id': 10,
              'zone_id': 1,
              'name': 'وسط تلا',
              'name_ar': 'وسط تلا',
              'name_en': 'Central Tala',
              'slug': 'central-tala',
              'is_hub': true,
              'center_lat': 30.6805,
              'center_lng': 30.9426,
              'delivery_fee_local': 15,
              'delivery_fee_neighbor': 25,
              'delivery_fee_hub': 35,
              'free_delivery_min_order': 250,
              'is_active': true,
            },
            <String, dynamic>{
              'id': 11,
              'zone_id': 1,
              'name': 'بابل',
              'name_ar': 'بابل',
              'name_en': 'Babil',
              'slug': 'babil',
              'is_hub': 0,
              'center_lat': '30.6412',
              'center_lng': '30.9851',
              'delivery_fee_local': '20',
              'delivery_fee_neighbor': '30',
              'delivery_fee_hub': '40',
              'free_delivery_min_order': '300',
              'is_active': 1,
            },
          ],
        },
      );

      expect(resp.status, isTrue);
      expect(resp.zone?.id, 1);
      expect(resp.subZones.length, 2);

      final SubZoneModel hub = resp.subZones.first;
      expect(hub.id, 10);
      expect(hub.zoneId, 1);
      expect(hub.localizedName(true), 'وسط تلا');
      expect(hub.localizedName(false), 'Central Tala');
      expect(hub.slug, 'central-tala');
      expect(hub.isHub, isTrue);
      expect(hub.centerLat, 30.6805);
      expect(hub.centerLng, 30.9426);
      expect(hub.deliveryFeeLocal, 15.0);
      expect(hub.deliveryFeeNeighbor, 25.0);
      expect(hub.deliveryFeeHub, 35.0);
      expect(hub.freeDeliveryMinOrder, 250.0);
      expect(hub.isActive, isTrue);

      final SubZoneModel village = resp.subZones.last;
      expect(village.id, 11);
      expect(village.isHub, isFalse);
      expect(village.deliveryFeeLocal, 20.0);
      expect(village.deliveryFeeHub, 40.0);
      expect(village.freeDeliveryMinOrder, 300.0);
      expect(village.isActive, isTrue);
    });

    test(
      'ZoneController.getZoneSubZones fetches /api/v1/zones/{id}/sub-zones, caches results, and handles errors cleanly',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        bool failNext = false;
        final Dio dio = Dio();
        final _MockAdapter adapter = _MockAdapter((RequestOptions req) {
          if (failNext) {
            return _jsonBody(
              <String, dynamic>{'status': false, 'message': 'Server error'},
              statusCode: 500,
            );
          }
          return _jsonBody(<String, dynamic>{
            'status': true,
            'sub_zones': <dynamic>[
              <String, dynamic>{
                'id': 10,
                'zone_id': 1,
                'name': 'Central Tala',
                'name_en': 'Central Tala',
                'is_hub': true,
                'delivery_fee_local': 15,
                'is_active': true,
              },
            ],
          });
        });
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
        );

        final List<SubZoneModel> loaded = await controller.getZoneSubZones(1);
        expect(loaded.length, 1);
        expect(loaded.first.id, 10);
        expect(adapter.requests.length, 1);
        expect(adapter.requests.first.path, '/api/v1/zones/1/sub-zones');
        expect(controller.subZonesError, isNull);

        // Cached call does not re-hit network unless force: true
        final List<SubZoneModel> cached = await controller.getZoneSubZones(1);
        expect(cached.length, 1);
        expect(adapter.requests.length, 1);

        // Error on another zone is captured cleanly without throwing
        failNext = true;
        final List<SubZoneModel> errList = await controller.getZoneSubZones(99);
        expect(errList, isEmpty);
        expect(controller.subZonesError, isNotNull);
        expect(controller.isLoadingSubZones, isFalse);
      },
    );
  });

  group('OrderModel (Orders) Reroute Approval Parsing & Controller Submission',
      () {
    test(
      'parses delivery_tier, delivery_subsidy_amount, and pending_approval_payload from Map or JSON string',
      () {
        final Orders pendingOrder = Orders.fromJson(<String, dynamic>{
          'id': 501,
          'order_status': 'pending',
          'order_amount': 350,
          'discount_amount': 0,
          'shipping_cost': 15,
          'extra_discount': 0,
          'delivery_tier': 'hub_fallback',
          'delivery_subsidy_amount': 12.5,
          'pending_approval_payload': <String, dynamic>{
            'new_pharmacy_name': 'Central Care Hub',
            'new_sub_zone_name': 'Central Tala',
            'old_delivery_fee': 15,
            'new_delivery_fee': 35,
            'fee_delta': 20,
            'price_delta': 5.5,
            'total_delta': 25.5,
            'estimated_minutes': '35-45',
            'cod_delta_required': true,
          },
        });

        expect(pendingOrder.deliveryTier, 'hub_fallback');
        expect(pendingOrder.deliverySubsidyAmount, 12.5);
        expect(pendingOrder.pendingApprovalPayload, isNotNull);
        expect(pendingOrder.hasPendingRerouteApproval, isTrue);

        final PendingApprovalPayload? approval = pendingOrder.pendingApproval;
        expect(approval, isNotNull);
        expect(approval!.newPharmacyName, 'Central Care Hub');
        expect(approval.newSubZoneName, 'Central Tala');
        expect(approval.oldDeliveryFee, 15.0);
        expect(approval.newDeliveryFee, 35.0);
        expect(approval.feeDelta, 20.0);
        expect(approval.priceDelta, 5.5);
        expect(approval.totalDelta, 25.5);
        expect(approval.estimatedMinutes, '35-45');
        expect(approval.codDeltaRequired, isTrue);

        // JSON-encoded string payload also parses cleanly
        final Orders stringEncoded = Orders.fromJson(<String, dynamic>{
          'id': 502,
          'order_status': 'pending',
          'pending_approval_payload': jsonEncode(<String, dynamic>{
            'new_pharmacy_name': 'Al-Amal Pharmacy',
            'fee_delta': 10,
            'estimated_minutes': '25-35',
          }),
        });
        expect(stringEncoded.hasPendingRerouteApproval, isTrue);
        expect(stringEncoded.pendingApproval?.newPharmacyName,
            'Al-Amal Pharmacy');
        expect(stringEncoded.pendingApproval?.feeDelta, 10.0);

        // Non-pending order does NOT trigger pending reroute approval card
        final Orders confirmedOrder = Orders.fromJson(<String, dynamic>{
          'id': 503,
          'order_status': 'confirmed',
          'pending_approval_payload': <String, dynamic>{
            'new_pharmacy_name': 'Central Care Hub',
          },
        });
        expect(confirmedOrder.pendingApprovalPayload, isNotNull);
        expect(confirmedOrder.hasPendingRerouteApproval, isFalse);
      },
    );

    test(
      'OrderDetailsController.submitOrderApproval calls POST /api/v1/customer/order/{id}/approval and updates order',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          AppConstants.userLoginToken: 'customer-bearer',
        });
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final Dio dio = Dio();
        final _MockAdapter adapter = _MockAdapter((RequestOptions req) {
          return _jsonBody(<String, dynamic>{
            'status': true,
            'action': 'approve',
            'message': 'Order rerouted and confirmed',
            'order': <String, dynamic>{
              'id': 501,
              'order_status': 'confirmed',
              'order_amount': 370,
              'shipping_cost': 35,
              'delivery_tier': 'hub_fallback',
              'pending_approval_payload': null,
            },
          });
        });
        dio.httpClientAdapter = adapter;

        final DioClient dioClient = DioClient(
          AppConstants.baseUrl,
          dio,
          loggingInterceptor: LoggingInterceptor(),
          sharedPreferences: prefs,
        );
        final OrderDetailsController controller = OrderDetailsController(
          orderDetailsServiceInterface: OrderDetailsService(
            orderDetailsRepositoryInterface: OrderDetailsRepository(
              dioClient: dioClient,
            ),
          ),
        );

        final resp = await controller.submitOrderApproval(
          orderId: '501',
          decision: 'approve',
        );

        expect(resp.response?.statusCode, 200);
        final RequestOptions req = adapter.requests.last;
        expect(req.method, 'POST');
        expect(req.path, '/api/v1/customer/order/501/approval');
        expect((req.data as Map<String, dynamic>)['decision'], 'approve');
        expect(controller.orders?.id, 501);
        expect(controller.orders?.orderStatus, 'confirmed');
        expect(controller.orders?.hasPendingRerouteApproval, isFalse);
        expect(controller.isSubmittingApproval, isFalse);
      },
    );
  });

  group('Sprint 1 Localization Keys', () {
    test('en.json and ar.json are valid JSON with all Sprint 1 keys', () {
      const List<String> requiredKeys = <String>[
        'free_local_delivery',
        'delivery_fee_label',
        'minutes_short',
        'km_unit',
        'delivery_tier_local',
        'delivery_tier_neighbor',
        'delivery_tier_hub_fallback',
        'delivery_tier_reverse_cross',
        'estimated_cart_subtotal',
        'custom_pharmacy_pricing_note',
        'prescription_required_badge',
        'cold_chain_item_badge',
        'emergency_reroute_title',
        'emergency_reroute_subtitle',
        'alternative_pharmacy',
        'delivery_fee_change',
        'no_extra_fee',
        'item_price_difference',
        'total_difference',
        'estimated_delivery_time',
        'cod_delta_required_note',
        'approve_reroute',
        'remove_missing_items',
        'cancel_order',
        'reroute_decision_submitted',
        'reroute_decision_failed',
        'delivery_subsidy',
      ];

      for (final String lang in <String>['en', 'ar']) {
        final Map<String, dynamic> decoded = jsonDecode(
          File('assets/language/$lang.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        for (final String key in requiredKeys) {
          expect(decoded[key], isNotNull,
              reason: 'Missing "$key" in $lang.json');
          expect(
            decoded[key].toString().trim(),
            isNotEmpty,
            reason: 'Empty "$key" in $lang.json',
          );
        }
      }
    });
  });

  group('Sprint 1 Widget Tests', () {
    testWidgets(
      'CheckoutPharmacySelectorWidget renders delivery fee pills, sub-zone/tier, custom subtotal, Rx/Cold-Chain badges, and 1-tap switch skips closed pharmacies',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final SharedPreferences prefs = await SharedPreferences.getInstance();

        final Dio dio = Dio()
          ..httpClientAdapter =
              _MockAdapter((_) => _jsonBody(_sprint1MatchCartPayload()));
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

        // Sub-zone & delivery tier subtitle
        expect(
          find.byKey(const ValueKey<String>('pharmacy_subzone_subtitle_2')),
          findsOneWidget,
        );
        expect(find.textContaining('Central Tala · Local'), findsOneWidget);
        expect(find.textContaining('Babil · Neighboring Area'), findsOneWidget);

        // Delivery fee pills (free local delivery + paid surcharge delta + ETA)
        expect(
          find.textContaining('Free local delivery · 15-20 min'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Delivery: LE 30 (+LE 15) · 30-45 min'),
          findsOneWidget,
        );

        // Custom prices estimated subtotal note
        expect(
          find.byKey(const ValueKey<String>('pharmacy_custom_price_note_2')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Estimated subtotal: LE 320.50'),
          findsOneWidget,
        );

        // Prescription & Cold-Chain badges
        expect(
          find.byKey(const ValueKey<String>('pharmacy_rx_badge_2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('pharmacy_cold_chain_badge_2')),
          findsOneWidget,
        );

        // Select partial-stock pharmacy (id=5) -> warning card appears with 1-tap switch button
        await tester.ensureVisible(find.text('El-Nour Pharmacy'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('El-Nour Pharmacy'));
        await tester.pumpAndSettle();
        expect(controller.selectedPharmacyId, 5);
        expect(
          find.byKey(
              const ValueKey<String>('checkout_pharmacy_missing_warning_card')),
          findsOneWidget,
        );

        // Tap 1-tap Switch button -> skips closed pharmacy (id=1) and selects open full-match (id=2)
        final Finder switchBtn = find.byKey(
          const ValueKey<String>('checkout_switch_available_pharmacy_btn'),
        );
        await tester.ensureVisible(switchBtn);
        await tester.pumpAndSettle();
        await tester.tap(switchBtn);
        await tester.pumpAndSettle();

        expect(controller.selectedPharmacyId, 2);
        expect(
          find.byKey(
              const ValueKey<String>('checkout_pharmacy_missing_warning_card')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'EmergencyRerouteApprovalCard displays alternative pharmacy, fee delta, ETA and triggers all 3 decisions',
      (WidgetTester tester) async {
        final List<String> tappedDecisions = <String>[];
        final PendingApprovalPayload payload = PendingApprovalPayload.fromMap(
          <String, dynamic>{
            'new_pharmacy_name': 'Central Care Hub',
            'new_sub_zone_name': 'Central Tala',
            'old_delivery_fee': 15,
            'new_delivery_fee': 35,
            'fee_delta': 20,
            'estimated_minutes': '35-45',
            'cod_delta_required': true,
          },
        );

        await tester.pumpWidget(
          MaterialApp(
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
                padding: const EdgeInsets.all(16),
                child: EmergencyRerouteApprovalCard(
                  payload: payload,
                  onDecision: (String d) async {
                    tappedDecisions.add(d);
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('emergency_reroute_approval_card')),
          findsOneWidget,
        );
        expect(find.textContaining('Central Care Hub'), findsOneWidget);
        expect(find.textContaining('+LE 20'), findsOneWidget);
        expect(find.textContaining('35-45 min'), findsOneWidget);
        expect(
          find.textContaining(
              'Additional difference will be collected upon delivery.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('reroute_approve_btn')));
        await tester.pumpAndSettle();
        await tester.tap(
            find.byKey(const ValueKey<String>('reroute_remove_missing_btn')));
        await tester.pumpAndSettle();
        await tester
            .tap(find.byKey(const ValueKey<String>('reroute_cancel_order_btn')));
        await tester.pumpAndSettle();

        expect(
          tappedDecisions,
          <String>['approve', 'remove_missing', 'cancel'],
        );
      },
    );
  });
}
