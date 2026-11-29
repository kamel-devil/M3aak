import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:kk_thotix_m3aak/features/search_product/widgets/partial_matched_widget.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/features/splash/domain/models/config_model.dart';
import 'package:kk_thotix_m3aak/localization/app_localization.dart';
import 'package:kk_thotix_m3aak/main.dart';
import 'package:kk_thotix_m3aak/theme/light_theme.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:provider/provider.dart';

class _SyncFileAppLocalization extends AppLocalization {
  final Map<String, String> _values;
  _SyncFileAppLocalization(super.locale, this._values);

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
    final String raw =
        File('assets/language/${locale.languageCode}.json').readAsStringSync();
    final Map<String, dynamic> decoded =
        jsonDecode(raw) as Map<String, dynamic>;
    final Map<String, String> map =
        decoded.map((String k, dynamic v) => MapEntry<String, String>(k, '$v'));
    return SynchronousFuture<AppLocalization>(
      _SyncFileAppLocalization(locale, map),
    );
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalization> old) =>
      false;
}

class _TestSplashController extends SplashController {
  _TestSplashController() : super(splashServiceInterface: null);

  final ConfigModel _fakeConfig = ConfigModel(
    currencyModel: 'single_currency',
    currencySymbolPosition: 'right',
    decimalPointSettings: 2,
  );

  final CurrencyList _egp = CurrencyList(
    id: 1,
    name: 'Egyptian Pound',
    symbol: 'LE',
    code: 'EGP',
    exchangeRate: 1.0,
  );

  @override
  ConfigModel? get configModel => _fakeConfig;

  @override
  CurrencyList? get myCurrency => _egp;

  @override
  CurrencyList? get usdCurrency => _egp;
}

class _WidgetFakeSearchService implements SearchProductServiceInterface {
  @override
  Future<dynamic> getSearchProductName(String name,
      {CancelToken? cancelToken}) async {
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: AppConstants.searchUri),
      statusCode: 200,
      data: <String, dynamic>{
        'total_size': 128,
        'products': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 7749,
            'name': 'بانادول اكسترا 48 قرص',
            'slug': 'panadol-extra-48',
            'product_type': 'physical',
            'unit_price': 120.0,
            'discount': 10.0,
            'discount_type': 'percent',
            'current_stock': 50,
            'thumbnail_full_url': <String, dynamic>{
              'key': '',
              'path': '',
              'status': 200,
            },
          },
          <String, dynamic>{
            'id': 7750,
            'name': 'Panadol Advance 24 Tabs',
            'slug': 'panadol-advance-24',
            'product_type': 'physical',
            'unit_price': 75.0,
            'discount': 0.0,
            'discount_type': 'flat',
            'current_stock': 10,
            'thumbnail_full_url': <String, dynamic>{
              'key': '',
              'path': '',
              'status': 200,
            },
          },
        ],
      },
    ));
  }

  @override
  Future<dynamic> getSearchProductList(
    String query,
    String? categoryIds,
    String? brandIds,
    String? authorIds,
    String? publishingIds,
    String? sort,
    String? priceMin,
    String? priceMax,
    int offset,
    String? productType, {
    String? code,
  }) async {
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: AppConstants.searchUri),
      statusCode: 200,
      data: <String, dynamic>{
        'total_size': 0,
        'limit': 20,
        'offset': offset,
        'products': <dynamic>[],
      },
    ));
  }

  @override
  Future<dynamic> saveSearchProductName(String searchAddress) async {}

  @override
  List<String> getSavedSearchProductName() => <String>[];

  @override
  Future<bool> clearSavedSearchProductName() async => true;

  @override
  Future<dynamic> getAuthorList(int? sellerId) async => null;

  @override
  Future<dynamic> getPublishingHouse(int? sellerId) async => null;
}

Widget _wrapWithApp({
  required Locale locale,
  required SearchProductController searchController,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SplashController>.value(
        value: _TestSplashController(),
      ),
      ChangeNotifierProvider<SearchProductController>.value(
        value: searchController,
      ),
    ],
    child: MaterialApp(
      navigatorKey: navigatorKey,
      locale: locale,
      theme: light(),
      supportedLocales: const <Locale>[
        Locale('en', 'US'),
        Locale('ar', 'EG'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        _SyncAppLocalizationDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  testWidgets('Live dropdown renders English results, prices, badge & CTA',
      (WidgetTester tester) async {
    final SearchProductController controller = SearchProductController(
      searchProductServiceInterface: _WidgetFakeSearchService(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrapWithApp(
      locale: const Locale('en', 'US'),
      searchController: controller,
      child: const SearchSuggestion(),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextFormField), 'panadol');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Verify total count badge from Elasticsearch total_size
    expect(find.text('128'), findsOneWidget);
    // Verify discounted final price & original strikethrough price (120 - 10% = 108.00)
    expect(find.text('LE 108.00'), findsOneWidget);
    expect(find.text('LE 120.00'), findsOneWidget);
    // Verify newly ported English localization key works (not raw key name)
    expect(find.text('View all results for “panadol”'), findsOneWidget);

    // Tapping clear icon resets search text and dismisses dropdown
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('128'), findsNothing);
    expect(controller.searchController.text, isEmpty);
  });

  testWidgets('Live dropdown renders Arabic localization cleanly',
      (WidgetTester tester) async {
    final SearchProductController controller = SearchProductController(
      searchProductServiceInterface: _WidgetFakeSearchService(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrapWithApp(
      locale: const Locale('ar', 'EG'),
      searchController: controller,
      child: const SearchSuggestion(),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextFormField), 'بانادول');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('المنتجات'), findsOneWidget);
    expect(find.text('عرض كل النتائج لـ “بانادول”'), findsOneWidget);
    expect(find.text('108.00 ج.م'), findsOneWidget);
  });

  testWidgets('fromCompare mode hides View-all CTA and constrains dropdown',
      (WidgetTester tester) async {
    final SearchProductController controller = SearchProductController(
      searchProductServiceInterface: _WidgetFakeSearchService(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_wrapWithApp(
      locale: const Locale('en', 'US'),
      searchController: controller,
      child: const SearchSuggestion(fromCompare: true, id: 5),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextFormField), 'panadol');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('128'), findsOneWidget);
    expect(find.textContaining('View all results for'), findsNothing);
  });
}
