import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_image_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/title_row_widget.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';

/// Horizontal carousel of active-zone Partner Pharmacies on Home.
///
/// Tapping any partner pharmacy navigates smoothly to its store screen
/// (`TopSellerProductScreen`) showing its real available Master Catalog products
/// with unified central pricing.
class PartnerPharmaciesHomeSection extends StatelessWidget {
  const PartnerPharmaciesHomeSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PartnerPharmacyController>(
      builder: (BuildContext context, PartnerPharmacyController controller, _) {
        final List<PartnerPharmacyModel> list = controller.pharmacies;
        if (list.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TitleRowWidget(
              title: getTranslated('partner_pharmacies', context) ??
                  'Partner Pharmacies',
            ),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimensions.paddingSizeDefault,
                ),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (BuildContext context, int index) {
                  final PartnerPharmacyModel pharmacy = list[index];
                  return _PartnerPharmacyHomeCard(pharmacy: pharmacy);
                },
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],
        );
      },
    );
  }
}

class _PartnerPharmacyHomeCard extends StatelessWidget {
  final PartnerPharmacyModel pharmacy;

  const _PartnerPharmacyHomeCard({required this.pharmacy});

  @override
  Widget build(BuildContext context) {
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final bool closed = pharmacy.isClosed;

    return SizedBox(
      width: 248,
      child: PressableScale(
        onTap: () {
          RouterHelper.getTopSellerRoute(
            action: RouteAction.push,
            sellerId: pharmacy.id,
            temporaryClose: pharmacy.temporaryClose,
            vacationStatus: pharmacy.vacationStatus,
            name: pharmacy.name,
            banner: pharmacy.banner,
            image: pharmacy.image,
            fromMore: true,
          );
        },
        child: GlassContainer(
          blur: false,
          radius: 22,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      gradient: AppPalette.brandGradient,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Container(
                            color: Theme.of(context).cardColor,
                            child: (pharmacy.image != null &&
                                    pharmacy.image!.isNotEmpty)
                                ? CustomImageWidget(
                                    image: pharmacy.image!,
                                    fit: BoxFit.cover,
                                    placeholder: Images.pharmacyIcon,
                                  )
                                : Image.asset(
                                    Images.pharmacyIcon,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          if (closed)
                            Container(
                              color: Colors.black.withValues(alpha: .55),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.schedule_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          pharmacy.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textBold.copyWith(
                            fontSize: Dimensions.fontSizeDefault,
                            color: textColor,
                          ),
                        ),
                        if (pharmacy.address != null &&
                            pharmacy.address!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppPalette.brandInk(context),
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  pharmacy.address!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textRegular.copyWith(
                                    fontSize: Dimensions.fontSizeExtraSmall + 1,
                                    color: Theme.of(context).hintColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Theme.of(context).hintColor,
                    textDirection: Directionality.of(context),
                  ),
                ],
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: closed
                            ? AppPalette.error.withValues(alpha: .10)
                            : AppPalette.success.withValues(alpha: .11),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            closed
                                ? Icons.schedule_rounded
                                : Icons.verified_outlined,
                            size: 13.5,
                            color: closed
                                ? AppPalette.error
                                : AppPalette.success,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              closed
                                  ? (getTranslated(
                                          pharmacy.temporaryClose
                                              ? 'temporary_closed'
                                              : 'close_for_now',
                                          context) ??
                                      getTranslated('closed_now', context) ??
                                      'Closed')
                                  : (getTranslated(
                                          'unified_central_pricing', context) ??
                                      'Unified central pricing'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textBold.copyWith(
                                fontSize: Dimensions.fontSizeExtraSmall + 0.5,
                                color: closed
                                    ? AppPalette.error
                                    : AppPalette.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
