import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/add_medication_sheet.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/helper/route_healper.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class MedicationsTabWidget extends StatelessWidget {
  final PatientProfileDetailModel detail;

  const MedicationsTabWidget({super.key, required this.detail});

  @override
  Widget build(BuildContext context) {
    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context);

    return RefreshIndicator(
      onRefresh: ctrl.refreshCurrentDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => AddMedicationSheet.show(context),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(
                    getTranslated('add_medication', context) ??
                        'Add Medication',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textBold.copyWith(color: Colors.white, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppPalette.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      ctrl.isSyncingOrders ? null : () => ctrl.syncPastOrders(),
                  icon: ctrl.isSyncingOrders
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(
                    getTranslated('sync_past_orders', context) ??
                        'Sync Past Orders',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textBold.copyWith(
                      fontSize: 13,
                      color: AppPalette.brandInk(context),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    side: BorderSide(
                      color: AppPalette.primary.withValues(alpha: .35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionHeader(
            title: getTranslated('active_medications', context) ??
                'Active & Chronic Medications',
            count: detail.activeMedications.length,
            color: AppPalette.success,
          ),
          const SizedBox(height: 10),
          if (detail.activeMedications.isEmpty)
            _EmptyMedicationsCard(
              message: getTranslated('no_active_medications', context) ??
                  'No active medications recorded yet. Add one manually or sync your past M3aak orders.',
            )
          else
            ...detail.activeMedications.map(
              (PatientMedicationModel med) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MedicationCard(
                  medication: med,
                  profiles: ctrl.profiles,
                ),
              ),
            ),
          if (detail.pastMedications.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            _SectionHeader(
              title: getTranslated('past_medications', context) ??
                  'Past Medications',
              count: detail.pastMedications.length,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 10),
            ...detail.pastMedications.map(
              (PatientMedicationModel med) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MedicationCard(
                  medication: med,
                  profiles: ctrl.profiles,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 4,
          height: 16,
          margin: const EdgeInsetsDirectional.only(end: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Expanded(
          child: Text(
            title,
            style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$count',
            style: textBold.copyWith(fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}

class _EmptyMedicationsCard extends StatelessWidget {
  final String message;
  const _EmptyMedicationsCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      radius: 20,
      child: Column(
        children: <Widget>[
          Icon(
            Icons.medication_liquid_rounded,
            size: 38,
            color: AppPalette.brandInk(context).withValues(alpha: .6),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
              color: Theme.of(context).hintColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  final PatientMedicationModel medication;
  final List<PatientProfileModel> profiles;

  const _MedicationCard({
    required this.medication,
    required this.profiles,
  });

  Future<void> _handleMenuAction(BuildContext context, String action) async {
    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context, listen: false);
    switch (action) {
      case 'edit':
        await AddMedicationSheet.show(context, existingMedication: medication);
        break;
      case 'mark_refilled':
        final int? targetProfileId =
            medication.patientProfileId ?? ctrl.activeProfileId;
        if (targetProfileId != null) {
          await ctrl.markMedicationRefilled(
            profileId: targetProfileId,
            medicationId: medication.id,
          );
        }
        break;
      case 'status_active':
        await ctrl.updateMedication(medication.id, <String, dynamic>{
          'status': 'active',
        });
        break;
      case 'status_completed':
        await ctrl.updateMedication(medication.id, <String, dynamic>{
          'status': 'completed',
        });
        break;
      case 'status_stopped':
        await ctrl.updateMedication(medication.id, <String, dynamic>{
          'status': 'stopped',
        });
        break;
      case 'toggle_chronic':
        await ctrl.updateMedication(medication.id, <String, dynamic>{
          'is_chronic': !medication.isChronic,
        });
        break;
      case 'toggle_hidden':
        await ctrl.updateMedication(medication.id, <String, dynamic>{
          'hidden_by_patient': !medication.hiddenByPatient,
        });
        break;
      case 'move':
        await _showMoveDialog(context, ctrl);
        break;
      case 'delete':
        final bool? confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              getTranslated('delete_medication', ctx) ?? 'Delete Medication?',
            ),
            content: Text(medication.medicineName),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(getTranslated('cancel', ctx) ?? 'Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  getTranslated('delete', ctx) ?? 'Delete',
                  style: const TextStyle(color: AppPalette.error),
                ),
              ),
            ],
          ),
        );
        if (confirm == true) {
          await ctrl.deleteMedication(medication.id);
        }
        break;
    }
  }

  Future<void> _showMoveDialog(
    BuildContext context,
    PatientProfileController ctrl,
  ) async {
    final List<PatientProfileModel> targets =
        profiles.where((p) => p.id != ctrl.activeProfileId).toList();
    if (targets.isEmpty) return;

    final int? targetId = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          getTranslated('move_to_family_member', ctx) ??
              'Move to Family Member',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: targets
              .map(
                (PatientProfileModel member) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppPalette.primary.withValues(alpha: .15),
                    child: Text(
                      member.fullName.isNotEmpty
                          ? member.fullName.characters.first.toUpperCase()
                          : '?',
                      style: textBold.copyWith(color: AppPalette.primary),
                    ),
                  ),
                  title: Text(member.fullName, style: textMedium),
                  subtitle: Text(
                    PatientProfileHelpers.relationLabel(ctx, member.relation),
                    style: textRegular.copyWith(fontSize: 12),
                  ),
                  onTap: () => Navigator.pop(ctx, member.id),
                ),
              )
              .toList(),
        ),
      ),
    );

    if (targetId != null) {
      await ctrl.updateMedication(medication.id, <String, dynamic>{
        'move_to_profile_id': targetId,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color sourceColor =
        PatientProfileHelpers.medicationSourceColor(medication.source);
    final bool isPast = medication.status != 'active';
    final bool showReorder =
        medication.canReorder && medication.productId != null;
    final bool hasUrgencyPill = medication.isChronic &&
        !isPast &&
        (medication.refillUrgency == 'overdue' ||
            medication.refillUrgency == 'due_today' ||
            medication.refillUrgency == 'upcoming');
    final bool hasDoseAlarms = !isPast &&
        medication.doseReminderEnabled &&
        medication.doseTimes.isNotEmpty;

    return GlassContainer(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: sourceColor.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  medication.isChronic
                      ? Icons.autorenew_rounded
                      : Icons.medication_rounded,
                  color: sourceColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      medication.medicineName,
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                        decoration: isPast ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (medication.activeIngredient != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        medication.activeIngredient!,
                        style: textRegular.copyWith(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: Theme.of(context).hintColor,
                ),
                onSelected: (String value) => _handleMenuAction(context, value),
                itemBuilder: (BuildContext ctx) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(getTranslated('edit', ctx) ?? 'Edit'),
                  ),
                  if (medication.isChronic && !isPast)
                    PopupMenuItem<String>(
                      value: 'mark_refilled',
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                            color: AppPalette.success,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            getTranslated('mark_refilled', ctx) ??
                                'Mark Refilled',
                            style: const TextStyle(color: AppPalette.success),
                          ),
                        ],
                      ),
                    ),
                  if (medication.status != 'active')
                    PopupMenuItem<String>(
                      value: 'status_active',
                      child: Text(
                        getTranslated('mark_as_active', ctx) ??
                            'Mark as Active',
                      ),
                    ),
                  if (medication.status != 'completed')
                    PopupMenuItem<String>(
                      value: 'status_completed',
                      child: Text(
                        getTranslated('mark_as_completed', ctx) ??
                            'Mark as Completed',
                      ),
                    ),
                  if (medication.status != 'stopped')
                    PopupMenuItem<String>(
                      value: 'status_stopped',
                      child: Text(
                        getTranslated('mark_as_stopped', ctx) ??
                            'Mark as Stopped',
                      ),
                    ),
                  PopupMenuItem<String>(
                    value: 'toggle_chronic',
                    child: Text(
                      medication.isChronic
                          ? (getTranslated('remove_chronic', ctx) ??
                              'Remove Chronic Tag')
                          : (getTranslated('mark_as_chronic', ctx) ??
                              'Mark as Chronic'),
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'toggle_hidden',
                    child: Text(
                      medication.hiddenByPatient
                          ? (getTranslated('show_in_doctor_share', ctx) ??
                              'Show in Doctor Share')
                          : (getTranslated('hide_from_doctor_share', ctx) ??
                              'Hide from Doctor Share'),
                    ),
                  ),
                  if (profiles.length > 1)
                    PopupMenuItem<String>(
                      value: 'move',
                      child: Text(
                        getTranslated('move_to_family_member', ctx) ??
                            'Move to Family Member',
                      ),
                    ),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(
                      getTranslated('delete', ctx) ?? 'Delete',
                      style: const TextStyle(color: AppPalette.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              _InfoChip(
                text: PatientProfileHelpers.medicationSourceLabel(
                  context,
                  medication.source,
                ),
                color: sourceColor,
              ),
              if (medication.isChronic)
                _InfoChip(
                  text: getTranslated('chronic_badge', context) ?? 'Chronic',
                  color: AppPalette.accent,
                  icon: Icons.repeat_rounded,
                ),
              if (hasUrgencyPill)
                _InfoChip(
                  text: PatientProfileHelpers.refillUrgencyLabel(
                    context,
                    urgency: medication.refillUrgency,
                    daysUntilRefill: medication.daysUntilRefill,
                  ),
                  color: PatientProfileHelpers.refillUrgencyTextColor(
                    context,
                    medication.refillUrgency,
                  ),
                  backgroundColor: PatientProfileHelpers.refillUrgencyColor(
                    medication.refillUrgency,
                  ).withValues(alpha: .14),
                  icon: PatientProfileHelpers.refillUrgencyIcon(
                    medication.refillUrgency,
                  ),
                ),
              if (hasDoseAlarms)
                _InfoChip(
                  text: medication.doseTimes.join(' · '),
                  color: AppPalette.info,
                  icon: Icons.alarm_on_rounded,
                  forceLtr: true,
                ),
              if (medication.snoozedUntil != null &&
                  medication.snoozedUntil!.isNotEmpty &&
                  !isPast)
                _InfoChip(
                  text:
                      '${getTranslated('snoozed_until', context) ?? 'Snoozed until'} ${PatientProfileHelpers.formatDateTime(medication.snoozedUntil, dateOnly: true)}',
                  color: Theme.of(context).hintColor,
                  icon: Icons.snooze_rounded,
                ),
              if (isPast)
                _InfoChip(
                  text: PatientProfileHelpers.medicationStatusLabel(
                    context,
                    medication.status,
                  ),
                  color: Theme.of(context).hintColor,
                ),
              if (medication.dosage != null)
                _InfoChip(
                  text: medication.dosage!,
                  color: AppPalette.info,
                  icon: Icons.science_outlined,
                ),
              if (medication.frequency != null)
                _InfoChip(
                  text: medication.frequency!,
                  color: AppPalette.success,
                  icon: Icons.schedule_rounded,
                ),
              if (medication.quantity != null)
                _InfoChip(
                  text: medication.quantity!,
                  color: AppPalette.primaryLight,
                ),
              if (medication.hiddenByPatient)
                _InfoChip(
                  text: getTranslated('hidden_from_share', context) ?? 'Hidden',
                  color: AppPalette.warning,
                  icon: Icons.visibility_off_outlined,
                ),
            ],
          ),
          if (medication.nextRefillDate != null ||
              medication.pharmacyName != null) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                if (medication.nextRefillDate != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.event_repeat_rounded,
                        size: 14,
                        color: AppPalette.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${getTranslated('next_refill', context) ?? 'Next Refill'}: ${PatientProfileHelpers.formatDateTime(medication.nextRefillDate, dateOnly: true)}',
                        style: textMedium.copyWith(
                          fontSize: 12,
                          color: AppPalette.warning,
                        ),
                      ),
                    ],
                  ),
                if (medication.pharmacyName != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.local_pharmacy_outlined,
                        size: 14,
                        color: Theme.of(context).hintColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        medication.pharmacyName!,
                        style: textRegular.copyWith(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (medication.pharmacistNote != null &&
              medication.pharmacistNote!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppPalette.info.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppPalette.info.withValues(alpha: .28),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.local_pharmacy_rounded,
                    size: 16,
                    color: AppPalette.info,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          getTranslated('pharmacist_note', context) ??
                              'Pharmacist Note',
                          style: textBold.copyWith(
                            fontSize: 12,
                            color: AppPalette.info,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          medication.pharmacistNote!,
                          style: textRegular.copyWith(
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (medication.patientNote != null &&
              medication.patientNote!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              medication.patientNote!,
              style: textRegular.copyWith(
                fontSize: 12,
                color: Theme.of(context).hintColor,
                height: 1.4,
              ),
            ),
          ],
          if (showReorder) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  RouterHelper.getProductDetailsRoute(
                    action: RouteAction.push,
                    productId: medication.productId,
                    slug: medication.productSlug ?? '',
                  );
                },
                icon: Icon(
                  Icons.shopping_bag_outlined,
                  size: 18,
                  color: AppPalette.brandInk(context),
                ),
                label: Text(
                  getTranslated('reorder_or_view_product', context) ??
                      'Reorder / View in M3aak',
                  style: textBold.copyWith(
                    fontSize: 13,
                    color: AppPalette.brandInk(context),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppPalette.tint(context),
                  side: BorderSide(
                    color: AppPalette.primary.withValues(alpha: .3),
                  ),
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String text;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;
  final bool forceLtr;

  const _InfoChip({
    required this.text,
    required this.color,
    this.backgroundColor,
    this.icon,
    this.forceLtr = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget label = Text(
      text,
      style: textMedium.copyWith(fontSize: 11.5, color: color),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          forceLtr
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: label,
                )
              : label,
        ],
      ),
    );
  }
}
