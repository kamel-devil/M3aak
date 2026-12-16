import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kk_thotix_m3aak/common/enums/data_source_enum.dart';
import 'package:kk_thotix_m3aak/data/model/api_response.dart';
import 'package:kk_thotix_m3aak/features/home/widgets/product_list_widget.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/product_controller.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/features/product/domain/services/product_service_interface.dart';
import 'package:kk_thotix_m3aak/features/product/enums/product_type.dart';
import 'package:provider/provider.dart';

class _FakeProductService implements ProductServiceInterface {
  final Map<int, Map<String, dynamic>> pages;
  final List<int> requestedOffsets = [];
  Completer<void>? page2Gate;

  _FakeProductService(this.pages);

  @override
  Future<ApiResponseModel<T>> getProductModelByType<T>({
    required int offset,
    required ProductType productType,
    required DataSourceEnum source,
  }) async {
    if (source == DataSourceEnum.local) {
      return ApiResponseModel.withError('no cache');
    }
    requestedOffsets.add(offset);
    if (offset == 2 && page2Gate != null) {
      await page2Gate!.future;
    }
    final payload = pages[offset] ??
        {'total_size': 25, 'limit': 10, 'offset': offset, 'products': []};
    final resp = Response(
      requestOptions: RequestOptions(path: '/api/v1/products/new-arrival'),
      statusCode: 200,
      data: payload,
    );
    return ApiResponseModel<T>.withSuccess(resp as T);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _makePage({
  required int offset,
  required int totalSize,
  required int startId,
  required int count,
}) {
  return {
    'total_size': totalSize,
    'limit': 10,
    'offset': offset,
    'products': List.generate(
      count,
      (i) => {
        'id': startId + i,
        'name': 'Medicine ${startId + i}',
        'unit_price': 50.0 + i,
        'discount': 0,
        'discount_type': 'flat',
        'current_stock': 10,
        'min_qty': 1,
        'product_type': 'physical',
      },
    ),
  };
}

void main() {
  test('ProductModel constructor assigns all fields properly', () {
    final model = ProductModel(
      totalSize: 9886,
      limit: 10,
      offset: 2,
      minPrice: 5.0,
      maxPrice: 500.0,
      products: [Product(id: 1, name: 'Panadol')],
    );

    expect(model.totalSize, 9886);
    expect(model.limit, 10);
    expect(model.offset, 2);
    expect(model.minPrice, 5.0);
    expect(model.maxPrice, 500.0);
    expect(model.products?.length, 1);
  });

  test('ProductModel.mergeNextPage returns new instance and deduplicates IDs', () {
    final page1 = ProductModel.fromJson(
      _makePage(offset: 1, totalSize: 25, startId: 1, count: 10),
    );
    final page2WithOverlap = ProductModel.fromJson(
      _makePage(offset: 2, totalSize: 25, startId: 10, count: 10),
    );

    final merged = page1.mergeNextPage(page2WithOverlap);
    expect(identical(page1, merged), isFalse);
    expect(merged.offset, 2);
    expect(merged.totalSize, 25);
    expect(merged.products?.length, 19); // id 10 deduplicated
    expect(page1.products?.length, 10); // page1 list left untouched
  });

  test('ProductController pagination replaces selectedProductModel instance for Selector', () async {
    final service = _FakeProductService({
      1: _makePage(offset: 1, totalSize: 25, startId: 1, count: 10),
      2: _makePage(offset: 2, totalSize: 25, startId: 11, count: 10),
      3: _makePage(offset: 3, totalSize: 25, startId: 21, count: 5),
    });
    final controller = ProductController(productServiceInterface: service);

    await controller.getSelectedProductModel(1, isUpdate: false);
    await Future<void>.delayed(Duration.zero);
    final firstRef = controller.selectedProductModel;
    expect(firstRef, isNotNull);
    expect(firstRef!.products!.length, 10);
    expect(firstRef.offset, 1);

    await controller.getSelectedProductModel(2);
    final secondRef = controller.selectedProductModel;
    expect(secondRef, isNotNull);
    expect(identical(firstRef, secondRef), isFalse);
    expect(secondRef!.products!.length, 20);
    expect(secondRef.offset, 2);

    await controller.getSelectedProductModel(3);
    final thirdRef = controller.selectedProductModel;
    expect(identical(secondRef, thirdRef), isFalse);
    expect(thirdRef!.products!.length, 25);
    expect(thirdRef.offset, 3);
  });

  testWidgets('SliverPaginatedMasonryGrid loads subsequent pages on scroll and stops at end', (tester) async {
    final service = _FakeProductService({
      1: _makePage(offset: 1, totalSize: 25, startId: 1, count: 10),
      2: _makePage(offset: 2, totalSize: 25, startId: 11, count: 10),
      3: _makePage(offset: 3, totalSize: 25, startId: 21, count: 5),
    });
    final controller = ProductController(productServiceInterface: service);
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.runAsync(() async {
      await controller.getSelectedProductModel(1, isUpdate: false);
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<ProductController>.value(
        value: controller,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: scrollController,
              slivers: [
                Selector<ProductController, (ProductModel?, int, int?, int?)>(
                  selector: (_, c) => (
                    c.selectedProductModel,
                    c.selectedProductModel?.products?.length ?? 0,
                    c.selectedProductModel?.offset,
                    c.selectedProductModel?.totalSize,
                  ),
                  builder: (context, state, _) {
                    final model = state.$1!;
                    final products = model.products ?? const [];
                    return SliverPaginatedMasonryGrid(
                      scrollController: scrollController,
                      onPaginate: (next) =>
                          controller.getSelectedProductModel(next ?? 1),
                      totalSize: model.totalSize,
                      offset: model.offset,
                      limit: model.limit ?? 10,
                      itemCount: products.length,
                      itemBuilder: (context, index) => SizedBox(
                        height: 220,
                        child: Text(products[index].name ?? ''),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(controller.selectedProductModel?.products?.length, 10);

    // Scroll to bottom -> triggers page 2
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(controller.selectedProductModel?.products?.length, 20);
    expect(controller.selectedProductModel?.offset, 2);

    // Scroll to new bottom -> triggers page 3 (final 5 items)
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();
    await tester.pump();
    expect(controller.selectedProductModel?.products?.length, 25);
    expect(controller.selectedProductModel?.offset, 3);
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
    await tester.pump();
    expect(find.text('Medicine 25'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
