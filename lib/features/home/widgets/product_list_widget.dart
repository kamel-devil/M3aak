import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart'
    show SliverMasonryGrid;
import 'package:kk_thotix_m3aak/common/basewidget/no_internet_screen_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_shimmer_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_widget.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/product_controller.dart';
import 'package:kk_thotix_m3aak/features/product/domain/models/product_model.dart';
import 'package:kk_thotix_m3aak/helper/debounce_helper.dart';
import 'package:kk_thotix_m3aak/helper/responsive_helper.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class HomeProductListWidget extends StatelessWidget {
  final ScrollController? scrollController;
  const HomeProductListWidget({super.key, this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Selector<ProductController, ProductModel?>(
      selector: (_, productController) =>
          productController.selectedProductModel,
      builder: (context, selectedProductModel, child) {
        final products = selectedProductModel?.products ?? [];
        final totalSize = selectedProductModel?.totalSize;
        final offset = selectedProductModel?.offset;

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
  final Function(int? offset) onPaginate;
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
  int? _offset;
  late List<int?> _offsetList;
  bool _isLoading = false;
  final _debounce = DebounceHelper(milliseconds: 350);

  @override
  void initState() {
    super.initState();
    _offset = 1;
    _offsetList = [1];
    widget.scrollController?.addListener(_scrollListener);
  }

  @override
  void didUpdateWidget(covariant SliverPaginatedMasonryGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_scrollListener);
      widget.scrollController?.addListener(_scrollListener);
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_scrollListener);
    _debounce.dispose();
    super.dispose();
  }

  void _scrollListener() {
    final ScrollController? sc = widget.scrollController;
    if (sc == null || !sc.hasClients) return;
    if (sc.position.pixels >= sc.position.maxScrollExtent - 300 &&
        widget.totalSize != null &&
        !_isLoading &&
        widget.enabledPagination) {
      _debounce.run(_paginate);
    }
  }

  Future<void> _paginate() async {
    if (!mounted) return;
    final int pageSize = (widget.totalSize! / widget.limit!).ceil();
    if (_offset! < pageSize && !_offsetList.contains(_offset! + 1)) {
      setState(() => _isLoading = true);
      await widget.onPaginate(_offset! + 1);
      if (mounted) {
        setState(() {
          _offset = _offset! + 1;
          _offsetList.add(_offset);
          _isLoading = false;
        });
      }
    } else if (_isLoading && mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.offset != null) {
      _offset = widget.offset;
      _offsetList = [];
      for (int index = 1; index <= widget.offset!; index++) {
        _offsetList.add(index);
      }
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
          if (_isLoading ||
              (widget.totalSize != null &&
                  _offset! < (widget.totalSize! / widget.limit!).ceil() &&
                  !_offsetList.contains(_offset! + 1)))
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
