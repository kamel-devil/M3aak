import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class DoctorShareSheet extends StatefulWidget {
  const DoctorShareSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DoctorShareSheet(),
    );
  }

  @override
  State<DoctorShareSheet> createState() => _DoctorShareSheetState();
}

class _DoctorShareSheetState extends State<DoctorShareSheet> {
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _maxViewsController =
      TextEditingController(text: '20');

  int _durationMinutes = 60;
  bool _requirePin = true;
  bool _includeVitals = true;
  bool _includeAllergies = true;
  bool _includeMedications = true;
  bool _includePrescriptions = true;
  bool _includeDocuments = true;

  CreatedSharePassModel? _generatedPass;

  @override
  void dispose() {
    _labelController.dispose();
    _pinController.dispose();
    _maxViewsController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final String customPin = _pinController.text.trim();
    if (_requirePin &&
        customPin.isNotEmpty &&
        !RegExp(r'^\d{4}$').hasMatch(customPin)) {
      showCustomSnackBar(
        getTranslated('pin_must_be_4_digits', context) ??
            'PIN must be exactly 4 digits (or leave empty to auto-generate).',
        context,
      );
      return;
    }

    final int? maxViews = int.tryParse(_maxViewsController.text.trim());
    final Map<String, dynamic> body = <String, dynamic>{
      'duration_minutes': _durationMinutes,
      'require_pin': _requirePin,
      if (_requirePin && customPin.isNotEmpty) 'pin': customPin,
      if (_labelController.text.trim().isNotEmpty)
        'label': _labelController.text.trim(),
      if (maxViews != null && maxViews > 0) 'max_views': maxViews,
      'include_vitals': _includeVitals,
      'include_allergies': _includeAllergies,
      'include_medications': _includeMedications,
      'include_prescriptions': _includePrescriptions,
      'include_documents': _includeDocuments,
    };

    final CreatedSharePassModel? pass =
        await Provider.of<PatientProfileController>(context, listen: false)
            .createSharePass(body);

    if (pass != null && mounted) {
      setState(() => _generatedPass = pass);
    }
  }

  Future<void> _copyText(String text, String toastKey) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      showCustomSnackBar(
        getTranslated(toastKey, context) ?? 'Copied to clipboard',
        context,
        isError: false,
      );
    }
  }

  Future<void> _sharePass(CreatedSharePassModel pass) async {
    final StringBuffer msg = StringBuffer();
    msg.writeln(
      getTranslated('doctor_share_message_header', context) ??
          'M3aak Patient Health Summary:',
    );
    msg.writeln(pass.shareUrl);
    if (pass.shortCode.isNotEmpty) {
      msg.writeln(
        '${getTranslated('short_code', context) ?? 'Code'}: ${pass.shortCode}',
      );
    }
    if (pass.pin != null && pass.pin!.isNotEmpty) {
      msg.writeln('${getTranslated('access_pin', context) ?? 'PIN'}: ${pass.pin}');
    }
    await SharePlus.instance.share(ShareParams(text: msg.toString().trim()));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        minChildSize: 0.55,
        builder: (BuildContext context, ScrollController scrollController) {
          return Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: AppPalette.brandGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.qr_code_2_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        getTranslated('share_with_doctor_qr', context) ??
                            'Share with Doctor (QR)',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeExtraLarge,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _generatedPass != null
                    ? _buildGeneratedView(scrollController, _generatedPass!)
                    : _buildConfigureView(scrollController),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildConfigureView(ScrollController scrollController) {
    final List<({int minutes, String key, String fallback})> durations =
        <({int minutes, String key, String fallback})>[
      (minutes: 15, key: 'duration_15m', fallback: '15 min'),
      (minutes: 60, key: 'duration_1h', fallback: '1 hour'),
      (minutes: 1440, key: 'duration_24h', fallback: '24 hours'),
      (minutes: 4320, key: 'duration_72h', fallback: '72 hours'),
    ];

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            children: <Widget>[
              Text(
                getTranslated('share_duration', context) ?? 'Link Validity',
                style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: durations
                    .map(
                      (d) => ChoiceChip(
                        label: Text(getTranslated(d.key, context) ?? d.fallback),
                        selected: _durationMinutes == d.minutes,
                        selectedColor:
                            AppPalette.primary.withValues(alpha: .18),
                        onSelected: (_) =>
                            setState(() => _durationMinutes = d.minutes),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _labelController,
                      decoration: InputDecoration(
                        labelText:
                            getTranslated('share_label', context) ??
                                'Doctor / Clinic Label',
                        hintText:
                            getTranslated('share_label_hint', context) ??
                                'e.g. Dr. Ahmed',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _maxViewsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: getTranslated('max_views', context) ??
                            'Max Views',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppPalette.tint(context),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: <Widget>[
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppPalette.primary,
                      title: Text(
                        getTranslated('require_4_digit_pin', context) ??
                            'Protect with 4-Digit PIN',
                        style: textBold.copyWith(fontSize: 14),
                      ),
                      subtitle: Text(
                        getTranslated('require_pin_hint', context) ??
                            'Leave PIN blank to auto-generate a secure 4-digit code.',
                        style: textRegular.copyWith(fontSize: 12),
                      ),
                      value: _requirePin,
                      onChanged: (bool v) => setState(() => _requirePin = v),
                    ),
                    if (_requirePin) ...<Widget>[
                      TextField(
                        controller: _pinController,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          counterText: '',
                          isDense: true,
                          labelText:
                              getTranslated('custom_pin_optional', context) ??
                                  'Custom 4-digit PIN (Optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                getTranslated('what_to_share', context) ??
                    'Included Sections',
                style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault),
              ),
              const SizedBox(height: 6),
              _ScopeSwitchTile(
                title: getTranslated('patient_scope_vitals', context) ??
                    'Basic Info & Vitals',
                value: _includeVitals,
                onChanged: (bool v) => setState(() => _includeVitals = v),
              ),
              _ScopeSwitchTile(
                title: getTranslated('patient_scope_allergies', context) ??
                    'Allergies & Chronic Conditions',
                value: _includeAllergies,
                onChanged: (bool v) => setState(() => _includeAllergies = v),
              ),
              _ScopeSwitchTile(
                title: getTranslated('patient_scope_medications', context) ??
                    'Medications History',
                value: _includeMedications,
                onChanged: (bool v) => setState(() => _includeMedications = v),
              ),
              _ScopeSwitchTile(
                title:
                    getTranslated('patient_scope_prescriptions', context) ??
                        'Prescriptions',
                value: _includePrescriptions,
                onChanged: (bool v) =>
                    setState(() => _includePrescriptions = v),
              ),
              _ScopeSwitchTile(
                title: getTranslated('patient_scope_documents', context) ??
                    'Lab Reports & Radiology',
                value: _includeDocuments,
                onChanged: (bool v) => setState(() => _includeDocuments = v),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: Consumer<PatientProfileController>(
              builder:
                  (BuildContext context, PatientProfileController ctrl, _) {
                return SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: ctrl.isCreatingShare ? null : _generate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppPalette.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: ctrl.isCreatingShare
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.qr_code_rounded),
                    label: Text(
                      getTranslated('generate_qr_pass', context) ??
                          'Generate Doctor QR Pass',
                      style: textBold.copyWith(
                        color: Colors.white,
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGeneratedView(
    ScrollController scrollController,
    CreatedSharePassModel pass,
  ) {
    final bool hasSvg = pass.qrSvg.trim().contains('<svg');

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: <Widget>[
        Center(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppPalette.primary.withValues(alpha: .22),
                width: 1.5,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: .08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: hasSvg
                ? SvgPicture.string(
                    pass.qrSvg,
                    width: 210,
                    height: 210,
                    fit: BoxFit.contain,
                  )
                : const SizedBox(
                    width: 210,
                    height: 210,
                    child: Icon(
                      Icons.qr_code_2_rounded,
                      size: 140,
                      color: AppPalette.primaryDeep,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            getTranslated('scan_qr_with_doctor_hint', context) ??
                'Show this QR code to your doctor for instant read-only access.',
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
              color: Theme.of(context).hintColor,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: _CredentialPill(
                label: getTranslated('short_code', context) ?? 'Short Code',
                value: pass.shortCode,
                accent: AppPalette.primary,
                onCopy: () => _copyText(pass.shortCode, 'copied_to_clipboard'),
              ),
            ),
            if (pass.pin != null && pass.pin!.isNotEmpty) ...<Widget>[
              const SizedBox(width: 10),
              Expanded(
                child: _CredentialPill(
                  label: getTranslated('access_pin', context) ?? 'Access PIN',
                  value: pass.pin!,
                  accent: AppPalette.success,
                  onCopy: () => _copyText(pass.pin!, 'copied_to_clipboard'),
                ),
              ),
            ],
          ],
        ),
        if (pass.expiresAt != null) ...<Widget>[
          const SizedBox(height: 12),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Theme.of(context).hintColor,
                ),
                const SizedBox(width: 6),
                Text(
                  '${getTranslated('expires_at', context) ?? 'Expires:'} ${PatientProfileHelpers.formatDateTime(pass.expiresAt)}',
                  style: textRegular.copyWith(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _copyText(pass.shareUrl, 'link_copied'),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(getTranslated('copy_link', context) ?? 'Copy Link'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _sharePass(pass),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(getTranslated('share_link', context) ?? 'Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => PatientProfileHelpers.openUrlExternal(pass.shareUrl),
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: Text(
            getTranslated('open_doctor_link', context) ?? 'Open Link in Browser',
          ),
        ),
      ],
    );
  }
}

class _ScopeSwitchTile extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ScopeSwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeTrackColor: AppPalette.primary,
      title: Text(title, style: textMedium.copyWith(fontSize: 14)),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _CredentialPill extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onCopy;

  const _CredentialPill({
    required this.label,
    required this.value,
    required this.accent,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onCopy,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: .3)),
        ),
        child: Column(
          children: <Widget>[
            Text(
              label,
              style: textRegular.copyWith(
                fontSize: 11,
                color: Theme.of(context).hintColor,
              ),
            ),
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textBold.copyWith(
                        fontSize: 16,
                        letterSpacing: 1.2,
                        color: accent == AppPalette.primary
                            ? AppPalette.brandInk(context)
                            : accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: accent == AppPalette.primary
                        ? AppPalette.brandInk(context)
                        : accent,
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
