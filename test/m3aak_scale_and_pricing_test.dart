import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/common/basewidget/pharmacy_product_parts.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/cart/domain/models/cart_model.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/features/search_product/controllers/search_product_controller.dart';
import 'package:kk_thotix_m3aak/features/search_product/domain/services/search_product_service_interface.dart';
import 'package:kk_thotix_m3aak/helper/price_converter.dart';
import 'package:kk_thotix_m3aak/utill/app_constants.dart';

class _PaginatedCatalogService implements SearchProductServiceInterface {
  final int totalCatalogSize;
  final int pageSize;

  _PaginatedCatalogService({
    required this.totalCatalogSize,
    this.pageSize = 20,
  });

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
    final int startId = (offset - 1) * pageSize + 1;
    final int remaining = totalCatalogSize - (startId - 1);
    final int count = remaining <= 0
        ? 0
        : (remaining > pageSize ? pageSize : remaining);

    final List<Map<String, dynamic>> items = List<Map<String, dynamic>>.generate(
      count,
      (int i) => <String, dynamic>{
        'id': startId + i,
        'name': 'Medicine SKU #${startId + i} 500mg',
        'slug': 'medicine-sku-${startId + i}',
        'product_type': 'physical',
        'unit_price': 25.0 + ((startId + i) % 300),
        'discount': ((startId + i) % 5 == 0) ? 10.0 : 0.0,
        'discount_type': 'percent',
        'current_stock': (startId + i) % 40,
      },
    );

    return ApiResponseModel.withSuccess(Response(
      requestOptions: RequestOptions(path: AppConstants.searchUri),
      statusCode: 200,
      data: <String, dynamic>{
        'total_size': totalCatalogSize,
        'limit': pageSize,
        'offset': offset,
        'min_price': 25.0,
        'max_price': 324.0,
        'products': items,
      },
    ));
  }

  @override
  Future<dynamic> getSearchProductName(String name,
          {CancelToken? cancelToken}) async =>
      null;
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

void main() {
  group('10,000+ Pharmaceutical SKU Scale & Parsing Tests', () {
    test('parses 10,000 pharmacy products from JSON under 2000ms without crash',
        () {
      final List<Map<String, dynamic>> rawProducts =
          List<Map<String, dynamic>>.generate(
        10000,
        (int i) => <String, dynamic>{
          'id': i + 1,
          'name': 'دواء رقم ${i + 1} - Medicine SKU ${i + 1}',
          'slug': 'medicine-${i + 1}',
          'product_type': 'physical',
          'unit_price': 15.5 + (i % 500),
          'discount': i % 4 == 0 ? 5.0 : 0.0,
          'discount_type': 'percent',
          'current_stock': i % 100,
          'minimum_order_qty': 1,
          'thumbnail_full_url': <String, dynamic>{
            'key': 'sku_$i.jpg',
            'path': 'https://ma3ak.thotix.net/storage/product/sku_$i.jpg',
            'status': 200,
          },
        },
      );

      final Stopwatch sw = Stopwatch()..start();
      final ProductModel model = ProductModel.fromJson(<String, dynamic>{
        'total_size': 10000,
        'limit': 10000,
        'offset': 1,
        'min_price': 15.5,
        'max_price': 514.5,
        'products': rawProducts,
      });
      sw.stop();

      expect(model.totalSize, 10000);
      expect(model.products?.length, 10000);
      expect(model.products?.first.id, 1);
      expect(model.products?.last.id, 10000);
      expect(
        sw.elapsedMilliseconds,
        lessThan(2000),
        reason: 'Parsing 10k products took ${sw.elapsedMilliseconds}ms',
      );
    });

    test('ProductModel.fromJson skips malformed product items without crashing',
        () {
      final ProductModel model = ProductModel.fromJson(<String, dynamic>{
        'total_size': 3,
        'limit': 10,
        'offset': 1,
        'products': <dynamic>[
          <String, dynamic>{
            'id': 1,
            'name': 'Valid Medicine',
            'unit_price': 50.0,
            'current_stock': 5,
          },
          'corrupted-non-map-entry',
          <String, dynamic>{
            'id': 2,
            'name': 'Second Valid Medicine',
            'unit_price': 80.0,
            'current_stock': 12,
          },
        ],
      });

      expect(model.products?.length, 2);
      expect(model.products?[0].id, 1);
      expect(model.products?[1].id, 2);
    });

    test('accumulates paginated search results across 50 pages (1,000 SKUs)',
        () async {
      final SearchProductController controller = SearchProductController(
        searchProductServiceInterface:
            _PaginatedCatalogService(totalCatalogSize: 12000, pageSize: 20),
      );
      addTearDown(controller.dispose);

      for (int page = 1; page <= 50; page++) {
        await controller.searchProduct(query: 'medicine', offset: page);
      }

      expect(controller.searchedProduct?.totalSize, 12000);
      expect(controller.searchedProduct?.offset, 50);
      expect(controller.searchedProduct?.products?.length, 1000);
      expect(controller.searchedProduct?.products?.first.id, 1);
      expect(controller.searchedProduct?.products?.last.id, 1000);
    });
  });

  group('Pricing, Stock & Cart Model Integrity Tests', () {
    test('PriceConverter.calculation computes flat and percentage discounts accurately',
        () {
      expect(PriceConverter.calculation(100.0, 15.0, 'percent', 2), 30.0);
      expect(PriceConverter.calculation(100.0, 15.0, 'percentage', 3), 45.0);
      expect(PriceConverter.calculation(100.0, 12.5, 'flat', 4), 50.0);
      expect(PriceConverter.calculation(100.0, 12.5, 'amount', 2), 25.0);
      expect(PriceConverter.calculation(100.0, 10.0, 'unknown', 2), 0.0);
    });

    test('PriceConverter.longToShortPrice formats K/M/B magnitudes correctly',
        () {
      expect(PriceConverter.longToShortPrice(500), '500.00');
      expect(PriceConverter.longToShortPrice(10500), '10.50K');
      expect(PriceConverter.longToShortPrice(1500000), '1.50M');
      expect(PriceConverter.longToShortPrice(1200, withDecimalPoint: false), '1K');
    });

    test('ProductPricing detects stock, discounts, and clearance sales accurately',
        () {
      final Product inStockPhysical = Product.fromJson(<String, dynamic>{
        'id': 1,
        'name': 'Augmentin 1g',
        'product_type': 'physical',
        'unit_price': 150.0,
        'discount': 10.0,
        'discount_type': 'percent',
        'current_stock': 5,
      });
      final Product outOfStockPhysical = Product.fromJson(<String, dynamic>{
        'id': 2,
        'name': 'Insulin Pen',
        'product_type': 'physical',
        'unit_price': 300.0,
        'discount': 0.0,
        'discount_type': 'flat',
        'current_stock': 0,
      });
      final Product clearanceItem = Product.fromJson(<String, dynamic>{
        'id': 3,
        'name': 'Vitamin D3',
        'product_type': 'physical',
        'unit_price': 200.0,
        'discount': 0.0,
        'current_stock': 10,
        'clearance_sale': <String, dynamic>{
          'id': 9,
          'discount_amount': 25.0,
          'discount_type': 'percentage',
        },
      });

      expect(ProductPricing.inStock(inStockPhysical), isTrue);
      expect(ProductPricing.hasDiscount(inStockPhysical), isTrue);
      expect(ProductPricing.inStock(outOfStockPhysical), isFalse);
      expect(ProductPricing.hasDiscount(outOfStockPhysical), isFalse);
      expect(ProductPricing.hasDiscount(clearanceItem), isTrue);
    });

    test('CartModel.fromJson parses valid pharmacy cart item cleanly', () {
      final CartModel item = CartModel.fromJson(<String, dynamic>{
        'id': 99,
        'product_id': 7749,
        'name': 'Panadol Extra',
        'seller': 'M3aak Pharmacy',
        'seller_id': 1,
        'seller_is': 'admin',
        'price': 116.0,
        'discounted_price': 104.4,
        'quantity': 2,
        'max_quantity': 10,
        'discount': 11.6,
        'discount_type': 'flat',
        'tax': 0.0,
        'tax_model': 'exclude',
        'tax_type': 'percent',
        'shipping_cost': 20.0,
        'shipping_type': 'order_wise',
        'product_type': 'physical',
        'slug': 'panadol-extra',
        'is_product_available': 1,
        'is_checked': 1,
      });

      expect(item.id, 99);
      expect(item.productId, 7749);
      expect(item.price, 116.0);
      expect(item.quantity, 2);
      expect(item.isChecked, isTrue);
      expect(item.isProductAvailable, 1);
    });
  });
}
