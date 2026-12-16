import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/paginated_list_view_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_shimmer_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/product_widget.dart';
import 'package:kk_thotix_m3aak/features/product/controllers/seller_product_controller.dart';
import 'package:kk_thotix_m3aak/helper/responsive_helper.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';

class ShopFeaturedProductViewList extends StatefulWidget {
  final ScrollController scrollController;
  final int sellerId;
  const ShopFeaturedProductViewList({super.key, required this.scrollController, required this.sellerId});

  @override
  State<ShopFeaturedProductViewList> createState() => _ShopFeaturedProductViewListState();
}

class _ShopFeaturedProductViewListState extends State<ShopFeaturedProductViewList> {
  @override
  Widget build(BuildContext context) {
    return Consumer<SellerProductController>(
        builder: (context, productController, _) {
          return productController.sellerWiseFeaturedProduct != null?
          (productController.sellerWiseFeaturedProduct!.products != null && productController.sellerWiseFeaturedProduct!.products!.isNotEmpty)?
          PaginatedListView(scrollController: widget.scrollController,
              onPaginate: (offset) async => await productController.getSellerWiseFeaturedProductList(widget.sellerId.toString(), offset ?? 1),
              totalSize: productController.sellerWiseFeaturedProduct?.totalSize,
              offset: productController.sellerWiseFeaturedProduct?.offset,
              limit: productController.sellerWiseFeaturedProduct?.limit,
              itemView: RepaintBoundary(
                child: MasonryGridView.count(
                  itemCount: productController.sellerWiseFeaturedProduct?.products?.length,
                  crossAxisCount: ResponsiveHelper.isTab(context)? 3: 2,
                  padding: const EdgeInsets.all(0),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemBuilder: (BuildContext context, int index) => ProductWidget(productModel: productController.sellerWiseFeaturedProduct!.products![index]),
                ),
              )): const SizedBox() : ProductShimmer(isEnabled: productController.sellerWiseFeaturedProduct == null, isHomePage: false);
        }
    );
  }
}
