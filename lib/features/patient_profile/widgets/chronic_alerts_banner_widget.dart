import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class ChronicAlertsBannerWidget extends StatefulWidget {
  final ChronicAlertsSummaryModel summary;

  const ChronicAlertsBannerWidget({super.key, required this.summary});

  @override
  State<ChronicAlertsBannerWidget> createState() =>
      _ChronicAlertsBannerWidgetState();
}

class _ChronicAlertsBannerWidgetState extends State<ChronicAlertsBannerWidget> {
  static const int _initialVisibleCount = 2;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final List<ChronicRefillAlertModel> alerts = widget.summary.alerts;
    if (!widget.summary.enabled || alerts.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool hasOverflow = alerts.length > _initialVisibleCount;
    final List<ChronicRefillAlertModel> visibleAlerts =
        _expanded || !hasOverflow
            ? alerts
            : alerts.take(_initialVisibleCount).toList();

    final ChronicAlertsCountsModel counts = widget.summary.counts;
    final Color headerAccent = counts.overdue > 0
        ? AppPalette.error
        : (counts.dueToday > 0
            ? AppPalette.warning
            : const Color(0xFF0D9488));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: headerAccent.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.notifications_active_rounded,
                size: 16,
                color: headerAccent,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                getTranslated('chronic_refill_alerts', context) ??
                    'Medication Refill Alerts',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault),
              ),
            ),
            if (counts.overdue > 0) ...<Widget>[
              _CountPill(
                count: counts.overdue,
                color: AppPalette.error,
              ),
              const SizedBox(width: 4),
            ],
            if (counts.dueToday > 0) ...<Widget>[
              _CountPill(
                count: counts.dueToday,
                color: AppPalette.warning,
              ),
              const SizedBox(width: 4),
            ],
            if (counts.upcoming > 0)
              _CountPill(
                count: counts.upcoming,
                color: const Color(0xFF0D9488),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ...visibleAlerts.map(
          (ChronicRefillAlertModel alert) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChronicAlertCard(alert: alert),
          ),
        ),
        if (hasOverflow)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              icon: Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppPalette.brandInk(context),
              ),
              label: Text(
                _expanded
                    ? (getTranslated('show_less', context) ?? 'Show less')
                    : (getTranslated('show_all_alerts', context) ??
                            'Show all ({count})')
                        .replaceAll('{count}', '${alerts.length}'),
                style: textBold.copyWith(
                  fontSize: 12,
                  color: AppPalette.brandInk(context),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  final int count;
  final Color color;

  const _CountPill({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: textBold.copyWith(fontSize: 11.5, color: color),
      ),
    );
  }
}

class _ChronicAlertCard extends StatelessWidget {
  final ChronicRefillAlertModel alert;

  const _ChronicAlertCard({required this.alert});

  void _handleReorder() {
    if (alert.canReorder && alert.productId != null) {
      RouterHelper.getProductDetailsRoute(
        action: RouteAction.push,
        productId: alert.productId,
        slug: alert.productSlug ?? '',
      );
    } else {
      RouterHelper.getPrescriptionListRoute(
        action: RouteAction.push,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context);
    final bool isProcessing = ctrl.isProcessingAlert(alert.medicationId);
    final bool isDark = AppPalette.isDark(context);

    final Color urgencyColor =
        PatientProfileHelpers.refillUrgencyColor(alert.urgency);
    final Color urgencyTextColor =
        PatientProfileHelpers.refillUrgencyTextColor(context, alert.urgency);
    final IconData urgencyIcon =
        PatientProfileHelpers.refillUrgencyIcon(alert.urgency);
    final String urgencyLabel = PatientProfileHelpers.refillUrgencyLabel(
      context,
      urgency: alert.urgency,
      daysUntilRefill: alert.daysUntilRefill,
    );

    final bool canDirectReorder = alert.canReorder && alert.productId != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
      decoration: BoxDecoration(
        color: isDark
            ? urgencyColor.withValues(alpha: .14)
            : urgencyColor.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: urgencyColor.withValues(alpha: isDark ? .42 : .34),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: urgencyColor.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(urgencyIcon, size: 13, color: urgencyTextColor),
                          const SizedBox(width: 4),
                          Text(
                            urgencyLabel,
                            style: textBold.copyWith(
                              fontSize: 11.5,
                              color: urgencyTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (alert.profileName.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .cardColor
                              .withValues(alpha: isDark ? .55 : .85),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppPalette.glassBorder(context),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.person_outline_rounded,
                              size: 13,
                              color: AppPalette.brandInk(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              alert.profileName,
                              style: textMedium.copyWith(
                                fontSize: 11.5,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 28,
                height: 28,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  tooltip:
                      getTranslated('dismiss_alert', context) ?? 'Dismiss Alert',
                  onPressed: isProcessing
                      ? null
                      : () => ctrl.dismissMedicationAlert(
                            profileId: alert.patientProfileId,
                            medicationId: alert.medicationId,
                          ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  alert.dosage != null && alert.dosage!.isNotEmpty
                      ? '${alert.medicineName} • ${alert.dosage}'
                      : alert.medicineName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textBold.copyWith(
                    fontSize: Dimensions.fontSizeLarge,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                ),
              ),
            ],
          ),
          if (alert.nextRefillDate != null &&
              alert.nextRefillDate!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Icon(
                  Icons.calendar_today_rounded,
                  size: 13,
                  color: Theme.of(context).hintColor,
                ),
                const SizedBox(width: 5),
                Text(
                  '${getTranslated('next_refill', context) ?? 'Next Refill'}: ${PatientProfileHelpers.formatDateTime(alert.nextRefillDate, dateOnly: true)}',
                  style: textRegular.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: isProcessing ? null : _handleReorder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: urgencyColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  canDirectReorder
                      ? Icons.shopping_bag_outlined
                      : Icons.receipt_long_rounded,
                  size: 16,
                ),
                label: Text(
                  canDirectReorder
                      ? (getTranslated('reorder_now', context) ?? 'Reorder Now')
                      : (getTranslated(
                            'upload_prescription_to_refill',
                            context,
                          ) ??
                          'Upload Rx'),
                  style: textBold.copyWith(fontSize: 12, color: Colors.white),
                ),
              ),
              OutlinedButton.icon(
                onPressed: isProcessing
                    ? null
                    : () => ctrl.markMedicationRefilled(
                          profileId: alert.patientProfileId,
                          medicationId: alert.medicationId,
                        ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppPalette.success,
                  backgroundColor: AppPalette.success.withValues(alpha: .09),
                  side: BorderSide(
                    color: AppPalette.success.withValues(alpha: .40),
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: isProcessing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppPalette.success,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: Text(
                  getTranslated('mark_refilled', context) ?? 'Mark Refilled',
                  style: textBold.copyWith(
                    fontSize: 12,
                    color: AppPalette.success,
                  ),
                ),
              ),
              PopupMenuButton<int>(
                enabled: !isProcessing,
                onSelected: (int days) => ctrl.snoozeMedicationAlert(
                  profileId: alert.patientProfileId,
                  medicationId: alert.medicationId,
                  days: days,
                ),
                itemBuilder: (BuildContext ctx) => <PopupMenuEntry<int>>[
                  PopupMenuItem<int>(
                    value: 3,
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.snooze_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          getTranslated('snooze_3_days', ctx) ??
                              'Snooze 3 days',
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<int>(
                    value: 7,
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.snooze_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          getTranslated('snooze_7_days', ctx) ??
                              'Snooze 7 days',
                        ),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .cardColor
                        .withValues(alpha: isDark ? .55 : .85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppPalette.glassBorder(context),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.snooze_rounded,
                        size: 15,
                        color: AppPalette.brandInk(context),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        getTranslated('snooze', context) ?? 'Snooze',
                        style: textBold.copyWith(
                          fontSize: 12,
                          color: AppPalette.brandInk(context),
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 16,
                        color: AppPalette.brandInk(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
