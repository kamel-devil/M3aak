import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:intl/intl.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_app_bar_widget.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_image_widget.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:open_file/open_file.dart';
import 'package:photo_view/photo_view.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';

class PatientProfileHelpers {
  PatientProfileHelpers._();

  static const List<String> relations = <String>[
    'self',
    'father',
    'mother',
    'spouse',
    'child',
    'other',
  ];

  static const List<String> bloodTypes = <String>[
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const List<String> documentTypes = <String>[
    'lab_result',
    'radiology',
    'diagnosis_report',
    'external_prescription',
    'other',
  ];

  static const List<String> commonDrugAllergiesEn = <String>[
    'Penicillin',
    'Sulfa',
    'Aspirin',
    'NSAIDs',
    'Amoxicillin',
    'Codeine',
  ];

  static const List<String> commonDrugAllergiesAr = <String>[
    'البنسلين',
    'السلفا',
    'الأسبرين',
    'مسكنات NSAIDs',
    'أموكسيسيلين',
  ];

  static const List<String> commonChronicConditionsEn = <String>[
    'Hypertension',
    'Diabetes',
    'Asthma',
    'Thyroid',
    'Heart Disease',
    'Kidney Disease',
  ];

  static const List<String> commonChronicConditionsAr = <String>[
    'ضغط الدم المرتفع',
    'السكري',
    'الربو',
    'الغدة الدرقية',
    'أمراض القلب',
    'أمراض الكلى',
  ];

  static String relationLabel(BuildContext context, String relation) {
    final String key = 'patient_relation_$relation';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return relation;
  }

  static String documentTypeLabel(BuildContext context, String docType) {
    final String key = 'patient_doc_type_$docType';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return docType;
  }

  static IconData documentTypeIcon(String docType) {
    switch (docType) {
      case 'lab_result':
        return Icons.biotech_rounded;
      case 'radiology':
        return Icons.medical_information_rounded;
      case 'diagnosis_report':
        return Icons.assignment_turned_in_rounded;
      case 'external_prescription':
        return Icons.receipt_long_rounded;
      default:
        return Icons.description_rounded;
    }
  }

  static Color documentTypeColor(String docType) {
    switch (docType) {
      case 'lab_result':
        return AppPalette.info;
      case 'radiology':
        return AppPalette.primaryLight;
      case 'diagnosis_report':
        return AppPalette.success;
      case 'external_prescription':
        return AppPalette.warning;
      default:
        return AppPalette.primary;
    }
  }

  static String medicationSourceLabel(BuildContext context, String source) {
    final String key = 'patient_med_source_$source';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return source;
  }

  static Color medicationSourceColor(String source) {
    switch (source) {
      case 'order_auto':
        return AppPalette.primary;
      case 'prescription':
        return AppPalette.success;
      case 'pharmacist':
        return AppPalette.info;
      case 'manual':
      default:
        return AppPalette.warning;
    }
  }

  static String medicationStatusLabel(BuildContext context, String status) {
    final String key = 'patient_med_status_$status';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return status;
  }

  static String sectionLabel(BuildContext context, String section) {
    final String key = 'patient_scope_$section';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return section;
  }

  static String actorTypeLabel(BuildContext context, String actorType) {
    final String key = 'patient_actor_$actorType';
    final String? translated = getTranslated(key, context);
    if (translated != null && translated != key) return translated;
    return actorType;
  }

  static Color refillUrgencyColor(String urgency) {
    switch (urgency) {
      case 'overdue':
        return AppPalette.error;
      case 'due_today':
        return AppPalette.warning;
      case 'upcoming':
        return const Color(0xFF0D9488);
      default:
        return AppPalette.info;
    }
  }

  static Color refillUrgencyTextColor(BuildContext context, String urgency) {
    final bool dark = AppPalette.isDark(context);
    switch (urgency) {
      case 'overdue':
        return dark ? const Color(0xFFFCA5A5) : AppPalette.error;
      case 'due_today':
        return dark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
      case 'upcoming':
        return dark ? AppPalette.secondary : const Color(0xFF0F766E);
      default:
        return AppPalette.info;
    }
  }

  static IconData refillUrgencyIcon(String urgency) {
    switch (urgency) {
      case 'overdue':
        return Icons.warning_rounded;
      case 'due_today':
        return Icons.notifications_active_rounded;
      case 'upcoming':
        return Icons.event_repeat_rounded;
      default:
        return Icons.schedule_rounded;
    }
  }

  static String refillUrgencyLabel(
    BuildContext context, {
    required String urgency,
    int? daysUntilRefill,
  }) {
    if (urgency == 'overdue' ||
        (daysUntilRefill != null && daysUntilRefill < 0)) {
      final int overdueDays =
          daysUntilRefill != null ? daysUntilRefill.abs() : 0;
      if (overdueDays == 1) {
        return getTranslated('refill_overdue_1_day', context) ??
            'Overdue by 1 day';
      }
      if (overdueDays > 1) {
        final String tpl = getTranslated('refill_overdue_by_days', context) ??
            'Overdue by {days} days';
        return tpl.replaceAll('{days}', '$overdueDays');
      }
      return getTranslated('refill_overdue', context) ?? 'Overdue';
    }
    if (urgency == 'due_today' || daysUntilRefill == 0) {
      return getTranslated('refill_due_today', context) ?? 'Due Today';
    }
    if (daysUntilRefill != null && daysUntilRefill == 1) {
      return getTranslated('refill_in_1_day', context) ?? 'Tomorrow';
    }
    if (daysUntilRefill != null && daysUntilRefill > 1) {
      final String tpl =
          getTranslated('refill_in_days', context) ?? 'In {days} days';
      return tpl.replaceAll('{days}', '$daysUntilRefill');
    }
    return getTranslated('refill_upcoming', context) ?? 'Upcoming Refill';
  }

  static String formatHour24(int hour) =>
      '${hour.clamp(0, 23).toString().padLeft(2, '0')}:00';

  static String formatDateTime(String? raw, {bool dateOnly = false}) {
    if (raw == null || raw.trim().isEmpty) return '';
    final DateTime? parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return raw;
    return dateOnly
        ? DateFormat('d MMM yyyy').format(parsed)
        : DateFormat('d MMM yyyy, h:mm a').format(parsed);
  }

  static Future<void> openUrlExternal(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static void openImageViewer(
    BuildContext context,
    String imageUrl, {
    String? title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenImageViewerScreen(
          imageUrl: imageUrl,
          title: title,
        ),
      ),
    );
  }

  static void openNetworkPdfViewer(
    BuildContext context,
    String url, {
    required String title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _NetworkPdfViewerScreen(url: url, title: title),
      ),
    );
  }

  static void openLocalPdfViewer(
    BuildContext context,
    String filePath, {
    required String title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientLocalPdfViewerScreen(
          filePath: filePath,
          title: title,
        ),
      ),
    );
  }
}

class MedicalDisclaimerBanner extends StatelessWidget {
  final bool compact;
  const MedicalDisclaimerBanner({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: AppPalette.tint(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppPalette.primary.withValues(alpha: .22),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.verified_user_outlined,
            size: 20,
            color: AppPalette.brandInk(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  getTranslated('patient_medical_disclaimer_title', context) ??
                      'Non-Diagnostic Personal Health Record',
                  style: textBold.copyWith(
                    fontSize: 13,
                    color: AppPalette.brandInk(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  getTranslated('patient_medical_disclaimer_body', context) ??
                      'This record organizes your medications and reports for reference and sharing with your doctor or pharmacist. It does not provide medical diagnosis or replace professional medical advice.',
                  style: textRegular.copyWith(
                    fontSize: 12,
                    height: 1.5,
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive chip-list editor used for Drug Allergies, Food Allergies, and
/// Chronic Conditions in both onboarding and the edit profile sheet.
class TagChipEditor extends StatefulWidget {
  final String label;
  final String hint;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final Color chipColor;
  final IconData icon;
  final List<String> suggestions;

  const TagChipEditor({
    super.key,
    required this.label,
    required this.hint,
    required this.values,
    required this.onChanged,
    required this.chipColor,
    required this.icon,
    this.suggestions = const <String>[],
  });

  @override
  State<TagChipEditor> createState() => _TagChipEditorState();
}

class _TagChipEditorState extends State<TagChipEditor> {
  final TextEditingController _inputController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _addTag(String raw) {
    final String cleaned = raw.trim();
    if (cleaned.isEmpty) return;
    final bool exists = widget.values.any(
      (v) => v.toLowerCase() == cleaned.toLowerCase(),
    );
    if (!exists) {
      widget.onChanged(<String>[...widget.values, cleaned]);
    }
    _inputController.clear();
  }

  void _removeTag(String tag) {
    widget.onChanged(widget.values.where((v) => v != tag).toList());
  }

  @override
  Widget build(BuildContext context) {
    final List<String> availableSuggestions = widget.suggestions
        .where(
          (s) => !widget.values.any(
            (v) => v.toLowerCase() == s.toLowerCase(),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(widget.icon, size: 17, color: widget.chipColor),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _inputController,
                textInputAction: TextInputAction.done,
                onSubmitted: _addTag,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppPalette.glassBorder(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppPalette.glassBorder(context)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () => _addTag(_inputController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.chipColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ],
        ),
        if (widget.values.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: widget.values
                .map(
                  (String item) => Chip(
                    label: Text(
                      item,
                      style: textMedium.copyWith(
                        fontSize: 12,
                        color: widget.chipColor,
                      ),
                    ),
                    backgroundColor: widget.chipColor.withValues(alpha: .12),
                    side: BorderSide(
                      color: widget.chipColor.withValues(alpha: .35),
                    ),
                    deleteIcon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: widget.chipColor,
                    ),
                    onDeleted: () => _removeTag(item),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
                .toList(),
          ),
        ],
        if (availableSuggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: availableSuggestions
                .map(
                  (String suggestion) => ActionChip(
                    label: Text(
                      '+ $suggestion',
                      style: textRegular.copyWith(fontSize: 12),
                    ),
                    backgroundColor: Theme.of(context).cardColor,
                    side: BorderSide(color: AppPalette.glassBorder(context)),
                    onPressed: () => _addTag(suggestion),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _FullscreenImageViewerScreen extends StatelessWidget {
  final String imageUrl;
  final String? title;

  const _FullscreenImageViewerScreen({required this.imageUrl, this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          title ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textBold.copyWith(color: Colors.white),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: getTranslated('open_external', context) ?? 'Open',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => PatientProfileHelpers.openUrlExternal(imageUrl),
          ),
        ],
      ),
      body: PhotoView.customChild(
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 3.5,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        child: Center(
          child: CustomImageWidget(
            image: imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

class _NetworkPdfViewerScreen extends StatelessWidget {
  final String url;
  final String title;

  const _NetworkPdfViewerScreen({required this.url, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: title,
        showResetIcon: true,
        reset: Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: IconButton(
            tooltip: getTranslated('open_external', context) ?? 'Open',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => PatientProfileHelpers.openUrlExternal(url),
          ),
        ),
      ),
      body: SfPdfViewerTheme(
        data: const SfPdfViewerThemeData(backgroundColor: Colors.white),
        child: SfPdfViewer.network(url),
      ),
    );
  }
}

class PatientLocalPdfViewerScreen extends StatelessWidget {
  final String filePath;
  final String title;

  const PatientLocalPdfViewerScreen({
    super.key,
    required this.filePath,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: title,
        showResetIcon: true,
        reset: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: getTranslated('open_external', context) ?? 'Open',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => OpenFile.open(filePath),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: IconButton(
                tooltip: getTranslated('share', context) ?? 'Share',
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    files: <XFile>[XFile(filePath)],
                    text: title,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: PDFView(
        filePath: filePath,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
      ),
    );
  }
}
