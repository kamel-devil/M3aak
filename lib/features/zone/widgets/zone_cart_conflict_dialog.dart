import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/features/zone/domain/models/zone_model.dart';
import 'package:kk_thotix_m3aak/localization/controllers/localization_controller.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

/// Displays a confirmation dialog when switching to [targetZone] conflicts with
/// items currently in the user's cart.
///
/// Returns `true` if the user chose to clear incompatible cart items and switch,
/// or `false` / `null` if the user chose to stay in the current zone.
Future<bool?> showZoneCartConflictDialog(
  BuildContext context, {
  required ZoneModel targetZone,
  ZoneModel? currentZone,
  required int incompatibleItemsCount,
  List<ZoneIncompatibleCartItem> incompatibleItems =
      const <ZoneIncompatibleCartItem>[],
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) => ZoneCartConflictDialog(
      targetZone: targetZone,
      currentZone: currentZone,
      incompatibleItemsCount: incompatibleItemsCount,
      incompatibleItems: incompatibleItems,
    ),
  );
}

class ZoneCartConflictDialog extends StatelessWidget {
  final ZoneModel targetZone;
  final ZoneModel? currentZone;
  final int incompatibleItemsCount;
  final List<ZoneIncompatibleCartItem> incompatibleItems;

  const ZoneCartConflictDialog({
    super.key,
    required this.targetZone,
    this.currentZone,
    required this.incompatibleItemsCount,
    this.incompatibleItems = const <ZoneIncompatibleCartItem>[],
  });

  @override
  Widget build(BuildContext context) {
    bool isArabic = Directionality.of(context) == TextDirection.rtl;
    try {
      isArabic = Provider.of<LocalizationController>(context, listen: false)
              .locale
              .languageCode ==
          'ar';
    } catch (_) {}

    final String targetName = targetZone.localizedName(isArabic);
    final String? currentName = currentZone?.localizedName(isArabic);
    final Color ink = Theme.of(context).textTheme.bodyLarge?.color ??
        AppPalette.lightInk;
    final Color hint = Theme.of(context).hintColor;

    final String title = getTranslated('cart_conflict_title', context) ??
        (isArabic
            ? 'عناصر السلة غير متاحة في هذه المنطقة'
            : 'Cart items unavailable in this zone');

    final String description =
        getTranslated('cart_conflict_description', context) ??
            (isArabic
                ? 'تحتوي سلتك على منتجات غير متوفرة في المنطقة المختارة. هل تريد تفريغ السلة والانتقال؟'
                : 'Your cart contains items that are unavailable in the selected zone. Remove them and switch?');

    final String countSuffix =
        getTranslated('cart_conflict_items_count', context) ??
            (isArabic ? 'منتج غير متاح' : 'unavailable item(s)');

    final String confirmPrefix =
        getTranslated('remove_items_and_switch_to', context) ??
            (isArabic
                ? 'إزالة العناصر غير المتاحة والانتقال إلى'
                : 'Remove unavailable items & switch to');

    final String stayLabel = (currentName != null && currentName.isNotEmpty)
        ? '${getTranslated('stay_in_zone', context) ?? (isArabic ? 'البقاء في' : 'Stay in')} $currentName'
        : (getTranslated('stay_in_current_zone', context) ??
            (isArabic ? 'البقاء في المنطقة الحالية' : 'Stay in current zone'));

    final List<ZoneIncompatibleCartItem> namedItems = incompatibleItems
        .where((ZoneIncompatibleCartItem e) => e.name.trim().isNotEmpty)
        .take(3)
        .toList();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppPalette.glassBorder(context)),
          boxShadow: AppPalette.softShadow(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.warning.withValues(alpha: .16),
                border: Border.all(
                  color: AppPalette.warning.withValues(alpha: .40),
                ),
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                color: AppPalette.warning,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textBold.copyWith(
                fontSize: Dimensions.fontSizeLarge,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                fontSize: Dimensions.fontSizeDefault,
                color: hint,
                height: 1.45,
              ),
            ),
            if (incompatibleItemsCount > 0) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppPalette.accent.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppPalette.accent.withValues(alpha: .24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppPalette.accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$incompatibleItemsCount $countSuffix',
                          style: textBold.copyWith(
                            fontSize: Dimensions.fontSizeSmall,
                            color: AppPalette.accent,
                          ),
                        ),
                      ],
                    ),
                    if (namedItems.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      for (final ZoneIncompatibleCartItem item in namedItems)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '• ${item.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textRegular.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: ink,
                            ),
                          ),
                        ),
                      if (incompatibleItemsCount > namedItems.length)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '+${incompatibleItemsCount - namedItems.length}',
                            style: textMedium.copyWith(
                              fontSize: Dimensions.fontSizeExtraSmall,
                              color: hint,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  '$confirmPrefix $targetName',
                  textAlign: TextAlign.center,
                  style: textBold.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ink,
                  side: BorderSide(color: AppPalette.glassBorder(context)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  stayLabel,
                  textAlign: TextAlign.center,
                  style: textMedium.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
