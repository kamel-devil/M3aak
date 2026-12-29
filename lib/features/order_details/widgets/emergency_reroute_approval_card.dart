import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/order/domain/models/order_model.dart';
import 'package:kk_thotix_m3aak/features/splash/controllers/splash_controller.dart';
import 'package:kk_thotix_m3aak/helper/price_converter.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

/// Emergency Pharmacy Reroute Approval Card displayed on pending orders when
/// `pending_approval_payload` is present.
///
/// Gives the customer full pricing/ETA transparency and 3 explicit actions:
/// `approve`, `remove_missing`, and `cancel`.
class EmergencyRerouteApprovalCard extends StatelessWidget {
  final PendingApprovalPayload payload;
  final bool isSubmitting;
  final String? submittingDecision;
  final Future<void> Function(String decision) onDecision;

  const EmergencyRerouteApprovalCard({
    super.key,
    required this.payload,
    required this.onDecision,
    this.isSubmitting = false,
    this.submittingDecision,
  });

  String _formatMoney(BuildContext context, double amount) {
    try {
      final SplashController splash =
          Provider.of<SplashController>(context, listen: false);
      if (splash.configModel != null && splash.myCurrency != null) {
        return PriceConverter.convertPrice(context, amount);
      }
    } catch (_) {}
    final bool isArabic =
        Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final String numStr = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return isArabic ? '$numStr ج.م' : 'LE $numStr';
  }

  String _formatSignedMoney(BuildContext context, double delta) {
    if (delta == 0) {
      return getTranslated('no_extra_fee', context) ?? 'No extra fee';
    }
    final String sign = delta > 0 ? '+' : '−';
    return '$sign${_formatMoney(context, delta.abs())}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = AppPalette.isDark(context);
    final Color? textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final Color amberInk = isDark
        ? AppPalette.warning
        : (Color.lerp(AppPalette.warning, Colors.black, .42) ??
            AppPalette.warning);
    final Color successInk =
        isDark ? const Color(0xFF34D399) : const Color(0xFF047857);

    final String pharmacyName = payload.newPharmacyName ??
        (getTranslated('alternative_pharmacy', context) ??
            'Alternative pharmacy');
    final String? subZoneName = payload.newSubZoneName;
    final double? feeDelta = payload.feeDelta;
    final double? priceDelta = payload.priceDelta;
    final double? totalDelta = payload.totalDelta;
    final String? eta = payload.estimatedMinutes;

    return GlassContainer(
      key: const ValueKey<String>('emergency_reroute_approval_card'),
      blur: false,
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppPalette.warning.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppPalette.warning.withValues(alpha: .45),
                    ),
                  ),
                  child: Icon(
                    Icons.alt_route_rounded,
                    color: amberInk,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        getTranslated('emergency_reroute_title', context) ??
                            'Pharmacy Reroute Approval Required',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeLarge,
                          color: amberInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        getTranslated('emergency_reroute_subtitle', context) ??
                            'We found an alternative pharmacy to fulfill your order. Please review the updated details below.',
                        style: textRegular.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: Theme.of(context).hintColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Details Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppPalette.tint(context).withValues(alpha: .65),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppPalette.warning.withValues(alpha: .35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _DetailRow(
                    icon: Icons.local_pharmacy_rounded,
                    iconColor: AppPalette.brandInk(context),
                    label: getTranslated('alternative_pharmacy', context) ??
                        'Alternative Pharmacy',
                    value: subZoneName != null && subZoneName.isNotEmpty
                        ? '$pharmacyName · $subZoneName'
                        : pharmacyName,
                    valueColor: textColor,
                  ),
                  if (feeDelta != null) ...<Widget>[
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.local_shipping_outlined,
                      iconColor: feeDelta > 0 ? amberInk : successInk,
                      label: getTranslated('delivery_fee_change', context) ??
                          'Delivery Fee Change',
                      value: _formatSignedMoney(context, feeDelta),
                      valueColor: feeDelta > 0 ? amberInk : successInk,
                    ),
                  ],
                  if (payload.oldDeliveryFee != null &&
                      payload.newDeliveryFee != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 26),
                      child: Text(
                        '${_formatMoney(context, payload.oldDeliveryFee!)} → ${_formatMoney(context, payload.newDeliveryFee!)}',
                        style: textRegular.copyWith(
                          fontSize: Dimensions.fontSizeExtraSmall + 1,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ),
                  ],
                  if (priceDelta != null && priceDelta != 0) ...<Widget>[
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.sell_outlined,
                      iconColor: priceDelta > 0 ? amberInk : successInk,
                      label: getTranslated('item_price_difference', context) ??
                          'Item Price Difference',
                      value: _formatSignedMoney(context, priceDelta),
                      valueColor: priceDelta > 0 ? amberInk : successInk,
                    ),
                  ],
                  if (totalDelta != null &&
                      totalDelta != 0 &&
                      totalDelta != feeDelta) ...<Widget>[
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.receipt_long_outlined,
                      iconColor: totalDelta > 0 ? amberInk : successInk,
                      label: getTranslated('total_difference', context) ??
                          'Total Difference',
                      value: _formatSignedMoney(context, totalDelta),
                      valueColor: totalDelta > 0 ? amberInk : successInk,
                    ),
                  ],
                  if (eta != null && eta.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.schedule_rounded,
                      iconColor: AppPalette.info,
                      label: getTranslated('estimated_delivery_time', context) ??
                          'Estimated Delivery',
                      value:
                          '$eta ${getTranslated('minutes_short', context) ?? 'min'}',
                      valueColor: textColor,
                    ),
                  ],
                  if (payload.codDeltaRequired) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppPalette.warning.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.payments_outlined,
                              size: 16, color: amberInk),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              getTranslated(
                                      'cod_delta_required_note', context) ??
                                  'Additional difference will be collected upon delivery.',
                              style: textMedium.copyWith(
                                fontSize: Dimensions.fontSizeExtraSmall + 1,
                                color: amberInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Primary action: Approve
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                key: const ValueKey<String>('reroute_approve_btn'),
                onPressed: isSubmitting ? null : () => onDecision('approve'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.success,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: (isSubmitting && submittingDecision == 'approve')
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 19),
                label: Text(
                  getTranslated('approve_reroute', context) ?? 'Approve',
                  style: textBold.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Secondary actions: Remove Missing & Cancel Order
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('reroute_remove_missing_btn'),
                      onPressed: isSubmitting
                          ? null
                          : () => onDecision('remove_missing'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppPalette.brandInk(context),
                        side: BorderSide(
                          color: AppPalette.brandInk(context)
                              .withValues(alpha: .45),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: (isSubmitting &&
                              submittingDecision == 'remove_missing')
                          ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppPalette.brandInk(context),
                              ),
                            )
                          : const Icon(Icons.remove_shopping_cart_outlined,
                              size: 17),
                      label: Text(
                        getTranslated('remove_missing_items', context) ??
                            'Remove Missing',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: AppPalette.brandInk(context),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      key: const ValueKey<String>('reroute_cancel_order_btn'),
                      onPressed:
                          isSubmitting ? null : () => onDecision('cancel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppPalette.error,
                        side: BorderSide(
                          color: AppPalette.error.withValues(alpha: .45),
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: (isSubmitting && submittingDecision == 'cancel')
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppPalette.error,
                              ),
                            )
                          : const Icon(Icons.cancel_outlined, size: 17),
                      label: Text(
                        getTranslated('cancel_order', context) ??
                            'Cancel Order',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: AppPalette.error,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: textRegular.copyWith(
                  fontSize: Dimensions.fontSizeExtraSmall + 1,
                  color: Theme.of(context).hintColor,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: textBold.copyWith(
                  fontSize: Dimensions.fontSizeSmall + 1,
                  color: valueColor ??
                      Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
