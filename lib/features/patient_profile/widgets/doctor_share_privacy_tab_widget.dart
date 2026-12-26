import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/doctor_share_sheet.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class DoctorSharePrivacyTabWidget extends StatelessWidget {
  final PatientProfileDetailModel detail;

  const DoctorSharePrivacyTabWidget({super.key, required this.detail});

  Future<void> _confirmRevoke(
    BuildContext context,
    PatientShareTokenModel token,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          getTranslated('revoke_share_link_title', ctx) ??
              'Revoke Doctor Share Link?',
        ),
        content: Text(
          getTranslated('revoke_share_link_confirm', ctx) ??
              'The doctor will immediately lose access through this QR code and link.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(getTranslated('cancel', ctx) ?? 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              getTranslated('instant_revoke', ctx) ?? 'Instant Revoke',
              style: const TextStyle(color: AppPalette.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await Provider.of<PatientProfileController>(context, listen: false)
          .revokeSharePass(token.id);
    }
  }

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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppPalette.brandGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppPalette.primary.withValues(alpha: .28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.qr_code_2_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            getTranslated('doctor_share_card_title', context) ??
                                'Temporary Doctor Access Pass',
                            style: textBold.copyWith(
                              color: Colors.white,
                              fontSize: Dimensions.fontSizeLarge,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            getTranslated('doctor_share_card_desc', context) ??
                                'Generate an expiring QR & link with optional PIN and revoke anytime.',
                            style: textRegular.copyWith(
                              color: Colors.white.withValues(alpha: .9),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () => DoctorShareSheet.show(context),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                    label: Text(
                      getTranslated('create_new_share_pass', context) ??
                          'Generate New Doctor QR Pass',
                      style: textBold.copyWith(
                        color: AppPalette.primaryDeep,
                        fontSize: 14,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppPalette.primaryDeep,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Container(
                width: 4,
                height: 16,
                margin: const EdgeInsetsDirectional.only(end: 8),
                decoration: BoxDecoration(
                  color: AppPalette.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: Text(
                  getTranslated('active_share_links', context) ??
                      'Active Share Links',
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.primary.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${detail.activeShares.length}',
                  style: textBold.copyWith(
                    fontSize: 12,
                    color: AppPalette.brandInk(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (detail.activeShares.isEmpty)
            GlassContainer(
              padding: const EdgeInsets.all(18),
              radius: 20,
              child: Text(
                getTranslated('no_active_share_links', context) ??
                    'No active doctor share links right now.',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(color: Theme.of(context).hintColor),
              ),
            )
          else
            ...detail.activeShares.map(
              (PatientShareTokenModel token) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ActiveShareCard(
                  token: token,
                  isRevoking: ctrl.isRevokingShare,
                  onRevoke: () => _confirmRevoke(context, token),
                ),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Container(
                width: 4,
                height: 16,
                margin: const EdgeInsetsDirectional.only(end: 8),
                decoration: BoxDecoration(
                  color: AppPalette.info,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: Text(
                  getTranslated('access_audit_log', context) ??
                      'Who Viewed My File',
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                ),
              ),
              IconButton(
                tooltip: getTranslated('refresh', context) ?? 'Refresh',
                onPressed: ctrl.isLoadingLogs ? null : ctrl.refreshAccessLogs,
                icon: ctrl.isLoadingLogs
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (detail.recentAccessLogs.isEmpty)
            GlassContainer(
              padding: const EdgeInsets.all(18),
              radius: 20,
              child: Text(
                getTranslated('no_access_logs_yet', context) ??
                    'No external views have been recorded yet.',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(color: Theme.of(context).hintColor),
              ),
            )
          else
            GlassContainer(
              blur: false,
              radius: 20,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: <Widget>[
                  for (int i = 0; i < detail.recentAccessLogs.length; i++) ...<Widget>[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 56,
                        endIndent: 14,
                        color: Theme.of(context).dividerColor,
                      ),
                    _AccessLogRow(log: detail.recentAccessLogs[i]),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 18),
          const MedicalDisclaimerBanner(),
        ],
      ),
    );
  }
}

class _ActiveShareCard extends StatelessWidget {
  final PatientShareTokenModel token;
  final bool isRevoking;
  final VoidCallback onRevoke;

  const _ActiveShareCard({
    required this.token,
    required this.isRevoking,
    required this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    final String viewsText = token.maxViews != null
        ? '${token.viewsCount} / ${token.maxViews}'
        : '${token.viewsCount}';

    return GlassContainer(
      blur: false,
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      (token.label != null && token.label!.isNotEmpty)
                          ? token.label!
                          : token.shortCode,
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.tint(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              token.shortCode,
                              style: textBold.copyWith(
                                fontSize: 11.5,
                                color: AppPalette.brandInk(context),
                              ),
                            ),
                          ),
                        ),
                        if (token.requiresPin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.success.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 12,
                                  color: AppPalette.success,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'PIN',
                                  style: textBold.copyWith(
                                    fontSize: 11,
                                    color: AppPalette.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: isRevoking ? null : onRevoke,
                icon: const Icon(
                  Icons.block_rounded,
                  size: 16,
                  color: AppPalette.error,
                ),
                label: Text(
                  getTranslated('instant_revoke', context) ?? 'Revoke',
                  style: textBold.copyWith(
                    fontSize: 12,
                    color: AppPalette.error,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppPalette.error.withValues(alpha: .5)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.visibility_outlined,
                    size: 14,
                    color: Theme.of(context).hintColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${getTranslated('views_count', context) ?? 'Views'}: $viewsText',
                    style: textRegular.copyWith(
                      fontSize: 12,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
              if (token.expiresAt != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: Theme.of(context).hintColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${getTranslated('expires_at', context) ?? 'Expires'}: ${PatientProfileHelpers.formatDateTime(token.expiresAt)}',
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
      ),
    );
  }
}

class _AccessLogRow extends StatelessWidget {
  final PatientAccessLogModel log;

  const _AccessLogRow({required this.log});

  IconData _icon() {
    switch (log.actorType) {
      case 'doctor_share_link':
        return Icons.qr_code_scanner_rounded;
      case 'pharmacist':
        return Icons.local_pharmacy_rounded;
      case 'pdf_export':
        return Icons.picture_as_pdf_rounded;
      default:
        return Icons.visibility_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppPalette.info.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(_icon(), size: 18, color: AppPalette.info),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (log.actorLabel != null && log.actorLabel!.isNotEmpty)
                      ? log.actorLabel!
                      : PatientProfileHelpers.actorTypeLabel(
                          context,
                          log.actorType,
                        ),
                  style: textMedium.copyWith(fontSize: 13.5),
                ),
                if (log.accessedAt != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    PatientProfileHelpers.formatDateTime(log.accessedAt),
                    style: textRegular.copyWith(
                      fontSize: 11.5,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
                if (log.viewedSections.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: log.viewedSections
                        .map(
                          (String sec) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.tint(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              PatientProfileHelpers.sectionLabel(context, sec),
                              style: textRegular.copyWith(
                                fontSize: 10.5,
                                color: AppPalette.brandInk(context),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
