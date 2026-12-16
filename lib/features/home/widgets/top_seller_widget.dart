import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/features/shop/controllers/shop_controller.dart';
import 'package:kk_thotix_m3aak/features/shop/domain/models/seller_model.dart';
import 'package:kk_thotix_m3aak/features/shop/widgets/seller_card.dart';
import 'package:provider/provider.dart';

class TopSellerWidget extends StatelessWidget {
  const TopSellerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<ShopController, (SellerModel?, int)>(
      selector: (ctx, shopController) => (
        shopController.topSellerModel,
        shopController.topSellerModel?.sellers?.length ?? 0,
      ),
      builder: (context, state, child) {
        final sellerModel = state.$1;
        return  (sellerModel?.sellers?.isNotEmpty ?? false) ? ListView.builder(
          itemCount: sellerModel?.sellers?.length,
          padding: EdgeInsets.zero,
          scrollDirection: Axis.horizontal,
          physics: const AlwaysScrollableScrollPhysics(),
          itemBuilder: (BuildContext context, int index) => SizedBox(width: MediaQuery.of(context).size.width * .70, child: SellerCard(
            sellerModel: sellerModel?.sellers?[index],
            isHomePage: true,
            index: index,
            length: sellerModel?.sellers?.length ?? 0,
          )),
        ) : const SizedBox();
      },
    );
  }
}



