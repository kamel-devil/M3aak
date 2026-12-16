import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart'
    show SliverMasonryGrid;
import 'package:kk_thotix_m3aak/common/basewidget/no_internet_screen_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_shimmer_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_widget.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/product_controller.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/helper/responsive_helper.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class HomeProductListWidget extends StatelessWidget {
  final ScrollController? scrollController;
  const HomeProductListWidget({super.key, this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Selector<ProductController, (ProductModel?, int, int?, int?)>(
      selector: (_, productController) {
        final model = productController.selectedProductModel;
        return (
          model,
          model?.products?.length ?? 0,
          model?.offset,
          model?.totalSize,
        );
      },
      builder: (context, state, child) {
        final selectedProductModel = state.$1;
        final products = selectedProductModel?.products ?? [];
        final totalSize = selectedProductModel?.totalSize;
        final offset = selectedProductModel?.offset;
        final limit = (selectedProductModel?.limit != null &&
                selectedProductModel!.limit! > 0)
            ? selectedProductModel.limit!
            : 10;

        if (products.isEmpty && selectedProductModel != null) {
          return const SliverToBoxAdapter(
            child: NoInternetOrDataScreenWidget(isNoInternet: false),
          );
        }

        if (products.isEmpty) {
          return const SliverToBoxAdapter(
            child: ProductShimmer(isHomePage: false, isEnabled: true),
          );
        }
        return SliverPaginatedMasonryGrid(
          scrollController: scrollController,
          onPaginate: (nextOffset) {
            return Provider.of<ProductController>(context, listen: false)
                .getSelectedProductModel(nextOffset ?? 1);
          },
          totalSize: totalSize,
          offset: offset,
          limit: limit,
          itemCount: products.length,
          crossAxisCount: ResponsiveHelper.isTab(context) ? 3 : 2,
          mainAxisSpacing: Dimensions.paddingSizeSmall,
          crossAxisSpacing: Dimensions.paddingSizeSmall,
          itemBuilder: (context, index) => ProductWidget(
            margin: 0,
            productModel: products[index],
          ),
        );
      },
    );
  }
}

class SliverPaginatedMasonryGrid extends StatefulWidget {
  final Future<void> Function(int? offset) onPaginate;
  final int? totalSize;
  final int? offset;
  final int? limit;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int crossAxisCount;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final bool enabledPagination;
  final ScrollController? scrollController;

  const SliverPaginatedMasonryGrid({
    super.key,
    required this.onPaginate,
    required this.totalSize,
    required this.offset,
    required this.itemCount,
    required this.itemBuilder,
    this.limit = 10,
    this.crossAxisCount = 2,
    this.mainAxisSpacing = 4.0,
    this.crossAxisSpacing = 4.0,
    this.enabledPagination = true,
    this.scrollController,
  });

  @override
  State<SliverPaginatedMasonryGrid> createState() =>
      _SliverPaginatedMasonryGridState();
}

class _SliverPaginatedMasonryGridState
    extends State<SliverPaginatedMasonryGrid> {
  int _offset = 1;
  bool _isLoading = false;

  int get _effectiveLimit =>
      (widget.limit != null && widget.limit! > 0) ? widget.limit! : 10;

  bool get _hasMore {
    final total = widget.totalSize;
    if (total == null || total <= 0) return false;
    final int pageSize = (total / _effectiveLimit).ceil();
    return _offset < pageSize && widget.itemCount < total;
  }

  @override
  void initState() {
    super.initState();
    _offset = widget.offset ?? 1;
    widget.scrollController?.addListener(_scrollListener);
  }

  @override
  void didUpdateWidget(covariant SliverPaginatedMasonryGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_scrollListener);
      widget.scrollController?.addListener(_scrollListener);
    }
    if (widget.offset != null) {
      _offset = widget.offset!;
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_scrollListener);
    super.dispose();
  }

  void _scrollListener() {
    final ScrollController? sc = widget.scrollController;
    if (sc == null || !sc.hasClients) return;
    if (sc.position.pixels >= sc.position.maxScrollExtent - 400 &&
        !_isLoading &&
        widget.enabledPagination &&
        _hasMore) {
      _paginate();
    }
  }

  Future<void> _paginate() async {
    if (!mounted || _isLoading || !_hasMore) return;
    final int nextOffset = _offset + 1;
    setState(() => _isLoading = true);
    try {
      await widget.onPaginate(nextOffset);
    } finally {
      if (mounted) {
        setState(() {
          if (widget.offset != null) {
            _offset = widget.offset!;
          }
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.offset != null && !_isLoading) {
      _offset = widget.offset!;
    }

    return SliverPadding(
      padding: const EdgeInsets.only(
        left: Dimensions.paddingSizeSmall,
        right: Dimensions.paddingSizeSmall,
        bottom: Dimensions.paddingSizeSmall,
      ),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverMasonryGrid.count(
            crossAxisCount: widget.crossAxisCount,
            mainAxisSpacing: widget.mainAxisSpacing,
            crossAxisSpacing: widget.crossAxisSpacing,
            childCount: widget.itemCount,
            itemBuilder: widget.itemBuilder,
          ),
          if (_isLoading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
