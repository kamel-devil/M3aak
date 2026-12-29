import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_image_widget.dart';
import 'package:kk_thotix_m3aak/features/checkout/widgets/checkout_ui.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/controllers/partner_pharmacy_controller.dart';
import 'package:kk_thotix_m3aak/features/pharmacy/domain/models/partner_pharmacy_model.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/helper/price_converter.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:kk_thotix_m3aak/utill/images.dart';
import 'package:provider/provider.dart';

String _formatPharmacyMoney(BuildContext context, double amount) {
  try {
    final SplashController splash =
        Provider.of<SplashController>(context, listen: false);
    if (splash.configModel != null && splash.myCurrency != null) {
      return PriceConverter.convertPrice(context, amount);
    }
  } catch (_) {}
  final bool isArabic =
      Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
  final String formatted = amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  return isArabic ? '$formatted ج.م' : 'LE $formatted';
}

String? _localizedDeliveryTierLabel(BuildContext context, String? tier) {
  switch ((tier ?? '').trim().toLowerCase()) {
    case 'local':
      return getTranslated('delivery_tier_local', context) ?? 'Local';
    case 'neighbor':
      return getTranslated('delivery_tier_neighbor', context) ??
          'Neighboring Area';
    case 'hub_fallback':
      return getTranslated('delivery_tier_hub_fallback', context) ??
          'Central Hub';
    case 'reverse_cross':
      return getTranslated('delivery_tier_reverse_cross', context) ??
          'Cross-Area';
    default:
      return null;
  }
}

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
                      Builder(
                        builder: (BuildContext context) {
                          final PartnerPharmacyModel? best =
                              controller.firstAvailableFullMatch;
                          final String baseLabel = getTranslated(
                                  'switch_to_available_pharmacy', context) ??
                              'Switch to available pharmacy';
                          final String ctaLabel = (best != null &&
                                  best.name.trim().isNotEmpty)
                              ? '$baseLabel · ${best.name.trim()}'
                              : baseLabel;
                          final Color successFg = isDark
                              ? const Color(0xFF34D399)
                              : const Color(0xFF047857);
                          return Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton.icon(
                              key: const ValueKey<String>(
                                  'checkout_switch_available_pharmacy_btn'),
                              onPressed: () {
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
                                    horizontal: 12, vertical: 7),
                                minimumSize: const Size(44, 36),
                                backgroundColor:
                                    AppPalette.success.withValues(alpha: .16),
                                foregroundColor: successFg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: BorderSide(
                                    color: AppPalette.success
                                        .withValues(alpha: .35),
                                  ),
                                ),
                              ),
                              icon:
                                  const Icon(Icons.swap_horiz_rounded, size: 17),
                              label: Text(
                                ctaLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textBold.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: successFg,
                                ),
                              ),
                            ),
                          );
                        },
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

  Widget? _buildDeliveryFeePill(BuildContext context, bool isDark) {
    if (pharmacy.isClosed || !pharmacy.hasDeliveryPricingInfo) {
      return null;
    }
    final String minUnit = getTranslated('minutes_short', context) ?? 'min';
    final String etaSuffix = (pharmacy.estimatedMinutes != null &&
            pharmacy.estimatedMinutes!.isNotEmpty)
        ? ' · ${pharmacy.estimatedMinutes} $minUnit'
        : '';

    if (pharmacy.isFreeLocalDelivery) {
      final Color freeFg =
          isDark ? const Color(0xFF34D399) : const Color(0xFF047857);
      final String label =
          '${getTranslated('free_local_delivery', context) ?? 'Free local delivery'}$etaSuffix';
      return _StatusChip(
        key: ValueKey<String>('pharmacy_delivery_pill_${pharmacy.id}'),
        icon: Icons.local_shipping_rounded,
        label: label,
        color: AppPalette.success,
        textColorOverride: freeFg,
      );
    }

    if (pharmacy.deliveryFee != null) {
      final String baseFee =
          _formatPharmacyMoney(context, pharmacy.deliveryFee!);
      final double delta = pharmacy.deliveryFeeDelta ?? 0;
      final String deltaSuffix = delta > 0
          ? ' (+${_formatPharmacyMoney(context, delta)})'
          : '';
      final String deliveryPrefix =
          getTranslated('delivery_fee_label', context) ?? 'Delivery';
      final String label = '$deliveryPrefix: $baseFee$deltaSuffix$etaSuffix';
      final Color pillColor = delta > 0 ? AppPalette.info : AppPalette.primary;
      final Color pillFg = delta > 0
          ? (isDark ? const Color(0xFFA5B4FC) : const Color(0xFF3730A3))
          : AppPalette.brandInk(context);
      return _StatusChip(
        key: ValueKey<String>('pharmacy_delivery_pill_${pharmacy.id}'),
        icon: Icons.local_shipping_outlined,
        label: label,
        color: pillColor,
        textColorOverride: pillFg,
      );
    }

    if (etaSuffix.isNotEmpty) {
      final Color etaFg =
          isDark ? const Color(0xFFA5B4FC) : const Color(0xFF3730A3);
      return _StatusChip(
        key: ValueKey<String>('pharmacy_delivery_pill_${pharmacy.id}'),
        icon: Icons.schedule_rounded,
        label: '${pharmacy.estimatedMinutes} $minUnit',
        color: AppPalette.info,
        textColorOverride: etaFg,
      );
    }

    return null;
  }

  String _buildSubZoneSubtitle(BuildContext context) {
    final List<String> parts = <String>[];
    if (pharmacy.subZoneName != null &&
        pharmacy.subZoneName!.trim().isNotEmpty) {
      parts.add(pharmacy.subZoneName!.trim());
    }
    final String? tierLabel =
        _localizedDeliveryTierLabel(context, pharmacy.deliveryTier);
    if (tierLabel != null && tierLabel.isNotEmpty) {
      parts.add(tierLabel);
    }
    if (pharmacy.deliveryDistanceKm != null &&
        pharmacy.deliveryDistanceKm! > 0) {
      final String kmUnit = getTranslated('km_unit', context) ?? 'km';
      parts.add('${pharmacy.deliveryDistanceKm!.toStringAsFixed(1)} $kmUnit');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final bool isDark = AppPalette.isDark(context);
    final bool disabled = pharmacy.isClosed;
    final String subZoneSubtitle = _buildSubZoneSubtitle(context);
    final Widget? deliveryPill = _buildDeliveryFeePill(context, isDark);
    final Color rxFg =
        isDark ? const Color(0xFFD8B4FE) : AppPalette.primaryDeep;
    final Color coldFg =
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0369A1);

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
                        if (subZoneSubtitle.isNotEmpty) ...<Widget>[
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
                                  subZoneSubtitle,
                                  key: ValueKey<String>(
                                      'pharmacy_subzone_subtitle_${pharmacy.id}'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textMedium.copyWith(
                                    fontSize: Dimensions.fontSizeExtraSmall + 1,
                                    color: AppPalette.brandInk(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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
                          runSpacing: 5,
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
                            if (deliveryPill != null) deliveryPill,
                            if (!disabled && pharmacy.hasPrescriptionItems)
                              _StatusChip(
                                key: ValueKey<String>(
                                    'pharmacy_rx_badge_${pharmacy.id}'),
                                icon: Icons.medical_information_outlined,
                                label: getTranslated(
                                        'prescription_required_badge',
                                        context) ??
                                    'Prescription required',
                                color: AppPalette.primaryLight,
                                textColorOverride: rxFg,
                              ),
                            if (!disabled && pharmacy.hasColdChainItems)
                              _StatusChip(
                                key: ValueKey<String>(
                                    'pharmacy_cold_chain_badge_${pharmacy.id}'),
                                icon: Icons.ac_unit_rounded,
                                label: getTranslated(
                                        'cold_chain_item_badge', context) ??
                                    'Cold-chain',
                                color: const Color(0xFF0284C7),
                                textColorOverride: coldFg,
                              ),
                          ],
                        ),
                        if (!disabled && pharmacy.hasCustomPrices) ...<Widget>[
                          const SizedBox(height: 6),
                          Row(
                            key: ValueKey<String>(
                                'pharmacy_custom_price_note_${pharmacy.id}'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.sell_outlined,
                                  size: 13.5,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  pharmacy.estimatedCartSubtotal != null
                                      ? '${getTranslated('estimated_cart_subtotal', context) ?? 'Estimated subtotal'}: ${_formatPharmacyMoney(context, pharmacy.estimatedCartSubtotal!)} · ${getTranslated('custom_pharmacy_pricing_note', context) ?? 'Includes pharmacy pricing'}'
                                      : (getTranslated(
                                              'custom_pharmacy_pricing_note',
                                              context) ??
                                          'Includes pharmacy pricing'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textMedium.copyWith(
                                    fontSize: Dimensions.fontSizeExtraSmall + 0.5,
                                    color: Theme.of(context).hintColor,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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
    super.key,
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
