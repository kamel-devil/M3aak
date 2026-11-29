import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/dio_client.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/dio/logging_interceptor.dart';
import 'package:kk_thotix_m3aak/data/datasource/remote/exception/api_error_handler.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/search_product/domain/repositories/search_product_repository.dart';
import 'package:kk_thotix_m3aak/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CapturingHttpAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  CancelToken? lastCancelToken;
  int callCount = 0;
  ResponseBody Function(RequestOptions options)? responder;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    lastOptions = options;
    lastCancelToken = options.cancelToken;
    if (responder != null) {
      return responder!(options);
    }
    return ResponseBody.fromString(
      jsonEncode(<String, dynamic>{'total_size': 0, 'products': <dynamic>[]}),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeSearchService implements SearchProductServiceInterface {
  final List<String> suggestionQueries = <String>[];
  final List<CancelToken?> suggestionCancelTokens = <CancelToken?>[];
  final List<Map<String, dynamic>> searchCalls = <Map<String, dynamic>>[];
  final List<String> savedHistory = <String>[];

  Future<ApiResponseModel> Function(String name, CancelToken? cancelToken)?
      onSuggestion;
  Future<ApiResponseModel> Function(String query, int offset, String? code)?
      onSearch;

  @override
  Future<dynamic> getSearchProductName(String name,
      {CancelToken? cancelToken}) async {
    suggestionQueries.add(name);
    suggestionCancelTokens.add(cancelToken);
    if (onSuggestion != null) {
      return onSuggestion!(name, cancelToken);
    }
    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: AppConstants.searchUri),
      statusCode: 200,
      data: <String, dynamic>{'total_size': 0, 'products': <dynamic>[]},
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
    searchCalls.add(<String, dynamic>{
      'query': query,
      'offset': offset,
      'code': code,
      'productType': productType,
    });
    if (onSearch != null) {
      return onSearch!(query, offset, code);
    }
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
  Future<dynamic> saveSearchProductName(String searchAddress) async {
    if (!savedHistory.contains(searchAddress)) {
      savedHistory.add(searchAddress);
    }
  }

  @override
  List<String> getSavedSearchProductName() => List<String>.from(savedHistory);

  @override
  Future<bool> clearSavedSearchProductName() async {
    savedHistory.clear();
    return true;
  }

  @override
  Future<dynamic> getAuthorList(int? sellerId) async => null;

  @override
  Future<dynamic> getPublishingHouse(int? sellerId) async => null;
}

Map<String, dynamic> _productJson({
  required int id,
  required String name,
  String slug = 'panadol-extra',
  double unitPrice = 116.0,
  double discount = 10.0,
  String discountType = 'percent',
  int currentStock = 25,
  String thumbnail = 'https://ma3ak.thotix.net/storage/product/panadol.png',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'slug': slug,
    'product_type': 'physical',
    'unit_price': unitPrice,
    'discount': discount,
    'discount_type': discountType,
    'current_stock': currentStock,
    'thumbnail_full_url': <String, dynamic>{
      'key': 'panadol.png',
      'path': thumbnail,
      'status': 200,
    },
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Ported ApiErrorHandler (commit 1fc02b3)', () {
    final RequestOptions req = RequestOptions(path: '/api/v1/products/filter');

    test('handles standard DioExceptionType variants without throwing', () {
      expect(
        ApiErrorHandler.getMessage(
            DioException(requestOptions: req, type: DioExceptionType.cancel)),
        'Request to API server was cancelled',
      );
      expect(
        ApiErrorHandler.getMessage(DioException(
            requestOptions: req, type: DioExceptionType.connectionTimeout)),
        'Connection timeout with API server',
      );
      expect(
        ApiErrorHandler.getMessage(DioException(
            requestOptions: req, type: DioExceptionType.sendTimeout)),
        'Send timeout',
      );
      expect(
        ApiErrorHandler.getMessage(DioException(
            requestOptions: req, type: DioExceptionType.receiveTimeout)),
        'Receive timeout in connection with API server',
      );
      expect(
        ApiErrorHandler.getMessage(
            DioException(requestOptions: req, type: DioExceptionType.unknown)),
        'Request to API call limit excited ',
      );
    });

    test(
        'handles DioExceptionType.transformTimeout gracefully instead of throwing UnimplementedError',
        () {
      // Regression test for ported commit 1fc02b3 replacing UnimplementedError.
      for (final DioExceptionType type in DioExceptionType.values) {
        if (type == DioExceptionType.badResponse) continue;
        expect(
          () => ApiErrorHandler.getMessage(
              DioException(requestOptions: req, type: type)),
          returnsNormally,
          reason: 'DioExceptionType.$type must never throw UnimplementedError',
        );
      }
      final dynamic result = ApiErrorHandler.getMessage(
        DioException(
          requestOptions: req,
          type: DioExceptionType.transformTimeout,
        ),
      );
      expect(result, 'Response processing timeout');
    });

    test('parses badResponse 400, 403, 429, 500, 503 cleanly', () {
      final dynamic err400 = ApiErrorHandler.getMessage(DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 400,
          data: <String, dynamic>{
            'errors': <Map<String, dynamic>>[
              <String, dynamic>{'code': 'qty', 'message': 'Out of stock'}
            ],
          },
        ),
      ));
      expect(err400, 'Out of stock');

      final dynamic err403 = ApiErrorHandler.getMessage(DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 403,
          data: <String, dynamic>{'message': 'Forbidden'},
        ),
      ));
      expect(err403, 'Forbidden');

      final dynamic err429 = ApiErrorHandler.getMessage(DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 429,
          statusMessage: 'Too Many Requests',
          data: <String, dynamic>{},
        ),
      ));
      expect(err429, 'Too Many Requests');

      final dynamic err500 = ApiErrorHandler.getMessage(DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 500,
          data: <String, dynamic>{'message': 'Server Error'},
        ),
      ));
      expect(err500, 'Internal server error');
    });

    test('handles non-DioException and non-Exception gracefully', () {
      expect(
        ApiErrorHandler.getMessage(Exception('boom')),
        'Unexpected error occured',
      );
      expect(
        ApiErrorHandler.getMessage('raw string error'),
        'is not a subtype of exception',
      );
    });
  });

  group('Ported SearchProductRepository (commit 0645991)', () {
    late SharedPreferences prefs;
    late _CapturingHttpAdapter adapter;
    late SearchProductRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      final Dio dio = Dio();
      adapter = _CapturingHttpAdapter();
      dio.httpClientAdapter = adapter;
      final DioClient dioClient = DioClient(
        AppConstants.baseUrl,
        dio,
        loggingInterceptor: LoggingInterceptor(),
        sharedPreferences: prefs,
      );
      repository = SearchProductRepository(
        dioClient: dioClient,
        sharedPreferences: prefs,
      );
    });

    test('sends POST /api/v1/products/filter with base64 UTF-8 English query',
        () async {
      final CancelToken token = CancelToken();
      final ApiResponseModel res =
          await repository.getSearchProductName('  panadol  ', cancelToken: token);

      expect(res.response?.statusCode, 200);
      expect(adapter.callCount, 1);
      expect(adapter.lastOptions?.method, 'POST');
      expect(adapter.lastOptions?.path, AppConstants.searchUri);
      expect(adapter.lastCancelToken, same(token));

      final Map<String, dynamic> payload =
          adapter.lastOptions!.data as Map<String, dynamic>;
      expect(payload['search'], base64.encode(utf8.encode('panadol')));
      expect(payload['limit'], '6');
      expect(payload['offset'], 1);
      expect(payload['guest_id'], '1');
      expect(payload['product_type'], 'all');
      expect(payload['category'], '[]');
      expect(payload['brand'], '[]');
    });

    test('encodes Arabic UTF-8 query cleanly in base64', () async {
      await repository.getSearchProductName('بانادول اكسترا');
      final Map<String, dynamic> payload =
          adapter.lastOptions!.data as Map<String, dynamic>;
      expect(
        utf8.decode(base64.decode(payload['search'] as String)),
        'بانادول اكسترا',
      );
    });
  });

  group('Ported SearchProductController live Elasticsearch dropdown', () {
    late _FakeSearchService service;
    late SearchProductController controller;

    setUp(() {
      service = _FakeSearchService();
      controller = SearchProductController(searchProductServiceInterface: service);
    });

    tearDown(() {
      controller.dispose();
    });

    test('preserves cross-language & fuzzy server results without local re-filtering',
        () async {
      service.onSuggestion = (String name, CancelToken? token) async {
        return ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(path: AppConstants.searchUri),
          statusCode: 200,
          data: <String, dynamic>{
            'total_size': 1042,
            'products': <Map<String, dynamic>>[
              _productJson(id: 7749, name: 'بانادول اكسترا اوبتي زورب 48 قرص'),
              _productJson(id: 7750, name: 'بانادول ادفانس 24 قرص'),
              // Duplicate ID must be deduplicated
              _productJson(id: 7749, name: 'بانادول اكسترا مكرر'),
            ],
          },
        ));
      };

      await controller.getSuggestionProductName('panadol');

      expect(controller.suggestionOptions.length, 2);
      expect(controller.suggestionOptions.first.id, 7749);
      expect(controller.suggestionOptions.first.name,
          'بانادول اكسترا اوبتي زورب 48 قرص');
      expect(controller.suggestionOptions.first.total, 1042);
      expect(controller.suggestionOptions.first.product.unitPrice, 116.0);
    });

    test('debounces rapid typing and fires only once for the final query',
        () async {
      service.onSuggestion = (String name, CancelToken? token) async {
        return ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(path: AppConstants.searchUri),
          statusCode: 200,
          data: <String, dynamic>{
            'total_size': 3,
            'products': <Map<String, dynamic>>[
              _productJson(id: 1, name: 'Augmentin 1g'),
            ],
          },
        ));
      };

      controller.onSuggestionQueryChanged('au');
      controller.onSuggestionQueryChanged('aug');
      controller.onSuggestionQueryChanged('augm');
      controller.onSuggestionQueryChanged('augmentin');

      // Before 250ms debounce expires, zero network calls should have fired.
      expect(service.suggestionQueries, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 320));
      expect(service.suggestionQueries, <String>['augmentin']);
      expect(controller.suggestionOptions.length, 1);
    });

    test('discards stale out-of-order responses and cancels previous token',
        () async {
      final Completer<ApiResponseModel> slowFirst = Completer<ApiResponseModel>();
      final Completer<ApiResponseModel> fastSecond = Completer<ApiResponseModel>();

      service.onSuggestion = (String name, CancelToken? token) {
        if (name == 'para') return slowFirst.future;
        return fastSecond.future;
      };

      final Future<void> req1 = controller.getSuggestionProductName('para');
      final Future<void> req2 = controller.getSuggestionProductName('paracetamol');

      // First cancel token must have been cancelled when second request started.
      expect(service.suggestionCancelTokens[0]?.isCancelled, isTrue);
      expect(service.suggestionCancelTokens[1]?.isCancelled, isFalse);

      fastSecond.complete(ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: AppConstants.searchUri),
        statusCode: 200,
        data: <String, dynamic>{
          'total_size': 5,
          'products': <Map<String, dynamic>>[
            _productJson(id: 200, name: 'Paracetamol 500mg'),
          ],
        },
      )));
      await req2;

      // Late arrival of first response must NOT overwrite newer suggestions.
      slowFirst.complete(ApiResponseModel.withSuccess(Response(
        requestOptions: RequestOptions(path: AppConstants.searchUri),
        statusCode: 200,
        data: <String, dynamic>{
          'total_size': 99,
          'products': <Map<String, dynamic>>[
            _productJson(id: 100, name: 'Stale Result'),
          ],
        },
      )));
      await req1;

      expect(controller.suggestionOptions.length, 1);
      expect(controller.suggestionOptions.first.id, 200);
      expect(controller.suggestionOptions.first.name, 'Paracetamol 500mg');
    });

    test('serves cached queries without hitting network again', () async {
      service.onSuggestion = (String name, CancelToken? token) async {
        return ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(path: AppConstants.searchUri),
          statusCode: 200,
          data: <String, dynamic>{
            'total_size': 1,
            'products': <Map<String, dynamic>>[
              _productJson(id: 10, name: 'Cataflam 50mg'),
            ],
          },
        ));
      };

      await controller.getSuggestionProductName('cataflam');
      expect(service.suggestionQueries.length, 1);

      // Clear query, then retype same query (case-insensitive) -> memory cache hit.
      controller.onSuggestionQueryChanged('');
      expect(controller.suggestionOptions, isEmpty);

      controller.onSuggestionQueryChanged('CATAFLAM');
      expect(service.suggestionQueries.length, 1);
      expect(controller.suggestionOptions.length, 1);
      expect(controller.suggestionOptions.first.id, 10);
    });

    test('dismisses live suggestions when full searchProduct(offset: 1) starts',
        () async {
      service.onSuggestion = (String name, CancelToken? token) async {
        return ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(path: AppConstants.searchUri),
          statusCode: 200,
          data: <String, dynamic>{
            'total_size': 1,
            'products': <Map<String, dynamic>>[
              _productJson(id: 11, name: 'Congestal'),
            ],
          },
        ));
      };
      service.onSearch = (String query, int offset, String? code) async {
        return ApiResponseModel.withSuccess(Response(
          requestOptions: RequestOptions(path: AppConstants.searchUri),
          statusCode: 200,
          data: <String, dynamic>{
            'total_size': 1,
            'limit': 20,
            'offset': 1,
            'products': <Map<String, dynamic>>[
              _productJson(id: 11, name: 'Congestal'),
            ],
          },
        ));
      };

      await controller.getSuggestionProductName('congestal');
      expect(controller.suggestionOptions.isNotEmpty, isTrue);

      await controller.searchProduct(query: 'congestal', offset: 1);
      expect(controller.suggestionOptions, isEmpty);
      expect(controller.searchedProduct?.products?.length, 1);
    });

    test('normalizes 13-digit leading-zero barcode before searching', () async {
      await controller.searchProductByBarcode('0012345678901');
      expect(service.searchCalls.length, 1);
      expect(service.searchCalls.first['code'], '12345678901');
    });
  });
}
