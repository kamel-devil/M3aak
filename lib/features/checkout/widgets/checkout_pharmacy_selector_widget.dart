import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_image_widget.dart';
import 'package:kk_thotix_m3aak/features/checkout/widgets/checkout_ui.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';

/// Smart Checkout pharmacy selector powered by `GET /api/v1/pharmacies/match-cart`.
///
/// Displays pharmacies pre-sorted by the backend (`matches_all == true` first)
/// with crisp availability badges, missing item names, and a clear amber warning
/// card whenever the user selects a pharmacy missing one or more cart items.
class CheckoutPharmacySelectorWidget extends StatelessWidget {
  const CheckoutPharmacySelectorWidget({super.key});

  String _formatMissingItemNames(List<PharmacyMissingItem> items) {
    final List<String> names = items
        .map((PharmacyMissingItem e) => e.name.trim())
        .where((String n) => n.isNotEmpty)
        .toList();
    if (names.isEmpty) return '';
    if (names.length <= 3) return names.join('، ');
    return '${names.take(3).join('، ')} +${names.length - 3}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PartnerPharmacyController>(
      builder: (BuildContext context, PartnerPharmacyController controller, _) {
        final List<PartnerPharmacyModel> pharmacies =
            controller.checkoutPharmacies;

        if (controller.isLoadingCheckout && pharmacies.isEmpty) {
          return CheckoutCard(
            icon: Icons.local_pharmacy_rounded,
            iconColor: AppPalette.primary,
            title: getTranslated('fulfilling_pharmacy', context) ??
                'Fulfilling Pharmacy',
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            ),
          );
        }

        if (pharmacies.isEmpty) {
          return const SizedBox.shrink();
        }

        final int? selectedId = controller.selectedPharmacyId;
        final PartnerPharmacyModel? selectedPharmacy =
            controller.selectedPharmacy;
        final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
        final bool isDark = AppPalette.isDark(context);
        final Color amberText = isDark
            ? AppPalette.warning
            : (Color.lerp(AppPalette.warning, Colors.black, .45) ??
                AppPalette.warning);

        return CheckoutCard(
          icon: Icons.local_pharmacy_rounded,
          iconColor: AppPalette.primary,
          title: getTranslated('fulfilling_pharmacy', context) ??
              'Fulfilling Pharmacy',
          trailing: controller.isLoadingCheckout
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppPalette.secondary.withValues(alpha: .18)
                        : Theme.of(context).primaryColor.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${pharmacies.length}',
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeSmall,
                      color: isDark
                          ? AppPalette.secondary
                          : AppPalette.primaryDeep,
                    ),
                  ),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Auto-assign option (default when selectedPharmacyId == null)
              _AutoAssignTile(
                selected: selectedId == null,
                onTap: () => controller.selectPharmacy(null),
              ),
              const SizedBox(height: 8),

              // Pre-sorted partner pharmacies (`matches_all == true` first)
              for (int i = 0; i < pharmacies.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: 8),
                _PharmacyOptionTile(
                  pharmacy: pharmacies[i],
                  selected: selectedId == pharmacies[i].id,
                  missingNamesText:
                      _formatMissingItemNames(pharmacies[i].missingItems),
                  amberText: amberText,
                  onTap: pharmacies[i].isClosed
                      ? null
                      : () => controller.selectPharmacy(
                            pharmacies[i].id,
                            fallbackPharmacy: pharmacies[i],
                          ),
                ),
              ],

              // Clear amber warning card if user selected a pharmacy with missing items
              if (selectedPharmacy != null &&
                  selectedPharmacy.hasMissingItems) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  key: const ValueKey<String>(
                      'checkout_pharmacy_missing_warning_card'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalette.warning.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppPalette.warning.withValues(alpha: .55),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              color: amberText,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  getTranslated(
                                          'selected_pharmacy_missing_items_title',
                                          context) ??
                                      'Selected pharmacy is missing items from your cart',
                                  style: textBold.copyWith(
                                    fontSize: Dimensions.fontSizeSmall + 1,
                                    color: amberText,
                                  ),
                                ),
                                if (selectedPharmacy
                                    .missingItems.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 4),
                                  Text(
                                    '${getTranslated('unavailable_items_label', context) ?? 'Unavailable'}: ${_formatMissingItemNames(selectedPharmacy.missingItems)}',
                                    style: textMedium.copyWith(
                                      fontSize: Dimensions.fontSizeSmall,
                                      color: textColor,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  getTranslated(
                                          'selected_pharmacy_missing_items_desc',
                                          context) ??
                                      'Choose another pharmacy with all items available or switch to auto-assign before placing your order.',
                                  style: textRegular.copyWith(
                                    fontSize: Dimensions.fontSizeExtraSmall + 1,
                                    color: Theme.of(context).hintColor,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          key: const ValueKey<String>(
                              'checkout_switch_available_pharmacy_btn'),
                          onPressed: () {
                            final PartnerPharmacyModel? best =
                                controller.firstAvailableFullMatch;
                            if (best != null) {
                              controller.selectPharmacy(
                                best.id,
                                fallbackPharmacy: best,
                              );
                            } else {
                              controller.selectPharmacy(null);
                            }
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: const Size(44, 34),
                            backgroundColor:
                                AppPalette.success.withValues(alpha: .16),
                            foregroundColor: AppPalette.success,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                          label: Text(
                            getTranslated(
                                    'switch_to_available_pharmacy', context) ??
                                'Switch to available pharmacy',
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeSmall,
                              color: AppPalette.success,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AutoAssignTile extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _AutoAssignTile({
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? primary.withValues(alpha: .08)
              : AppPalette.tint(context).withValues(alpha: .55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? primary : AppPalette.glassBorder(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            _RadioDot(selected: selected),
            const SizedBox(width: 10),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: AppPalette.brandGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppPalette.secondary,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    getTranslated('auto_assign_pharmacy', context) ??
                        'Auto-assign best available pharmacy',
                    style: textBold.copyWith(
                      fontSize: Dimensions.fontSizeDefault,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    getTranslated('auto_assign_pharmacy_hint', context) ??
                        'M3aak routes your order to the nearest pharmacy with full stock',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textRegular.copyWith(
                      fontSize: Dimensions.fontSizeExtraSmall + 1,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PharmacyOptionTile extends StatelessWidget {
  final PartnerPharmacyModel pharmacy;
  final bool selected;
  final String missingNamesText;
  final Color amberText;
  final VoidCallback? onTap;

  const _PharmacyOptionTile({
    required this.pharmacy,
    required this.selected,
    required this.missingNamesText,
    required this.amberText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final bool disabled = pharmacy.isClosed;

    final Color borderColor = selected
        ? (pharmacy.hasMissingItems ? AppPalette.warning : primary)
        : AppPalette.glassBorder(context);

    final Color bgColor = selected
        ? (pharmacy.hasMissingItems
            ? AppPalette.warning.withValues(alpha: .08)
            : primary.withValues(alpha: .07))
        : AppPalette.tint(context).withValues(alpha: disabled ? .25 : .45);

    return Opacity(
      opacity: disabled ? 0.58 : 1.0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _RadioDot(
                      selected: selected,
                      activeColor:
                          pharmacy.hasMissingItems ? AppPalette.warning : primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 40,
                      height: 40,
                      color: Theme.of(context).cardColor,
                      child: (pharmacy.image != null &&
                              pharmacy.image!.isNotEmpty)
                          ? CustomImageWidget(
                              image: pharmacy.image!,
                              fit: BoxFit.cover,
                              placeholder: Images.pharmacyIcon,
                            )
                          : Image.asset(Images.pharmacyIcon, fit: BoxFit.cover),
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
                          Text(
                            pharmacy.address!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textRegular.copyWith(
                              fontSize: Dimensions.fontSizeExtraSmall + 1,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: <Widget>[
                            if (disabled)
                              _StatusChip(
                                icon: Icons.schedule_rounded,
                                label: getTranslated(
                                        pharmacy.temporaryClose
                                            ? 'temporary_closed'
                                            : 'close_for_now',
                                        context) ??
                                    getTranslated('closed_now', context) ??
                                    'Closed',
                                color: AppPalette.error,
                              )
                            else if (pharmacy.hasAllCartItems)
                              _StatusChip(
                                icon: Icons.check_circle_rounded,
                                label:
                                    '${getTranslated('all_items_available', context) ?? 'All items available'} (${pharmacy.availableItemsCount}/${pharmacy.totalItemsCount})',
                                color: AppPalette.success,
                              )
                            else if (pharmacy.hasMissingItems)
                              _StatusChip(
                                icon: Icons.warning_amber_rounded,
                                label: pharmacy.totalItemsCount > 0
                                    ? '${getTranslated('missing_items', context) ?? 'Missing items'} (${pharmacy.availableItemsCount}/${pharmacy.totalItemsCount})'
                                    : (getTranslated(
                                            'missing_items', context) ??
                                        'Missing items'),
                                color: AppPalette.warning,
                                textColorOverride: amberText,
                              ),
                          ],
                        ),
                        if (!disabled &&
                            pharmacy.hasMissingItems &&
                            missingNamesText.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 5),
                          Text(
                            '${getTranslated('unavailable_items_label', context) ?? 'Unavailable'}: $missingNamesText',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textMedium.copyWith(
                              fontSize: Dimensions.fontSizeExtraSmall + 0.5,
                              color: amberText,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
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

class _RadioDot extends StatelessWidget {
  final bool selected;
  final Color? activeColor;

  const _RadioDot({
    required this.selected,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = activeColor ?? Theme.of(context).primaryColor;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? color : Colors.transparent,
        border: Border.all(
          color: selected ? color : Theme.of(context).hintColor.withValues(alpha: .5),
          width: 1.6,
        ),
      ),
      child: selected
          ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
          : null,
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color? textColorOverride;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
    this.textColorOverride,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg = textColorOverride ?? color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13.5, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textBold.copyWith(
                fontSize: Dimensions.fontSizeExtraSmall + 0.5,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
