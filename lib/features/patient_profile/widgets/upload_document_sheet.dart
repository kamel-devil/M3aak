import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:kk_thotix_m3aak/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

class UploadDocumentSheet extends StatefulWidget {
  const UploadDocumentSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const UploadDocumentSheet(),
    );
  }

  @override
  State<UploadDocumentSheet> createState() => _UploadDocumentSheetState();
}

class _UploadDocumentSheetState extends State<UploadDocumentSheet> {
  static const int _maxFiles = 5;
  static const int _maxFileBytes = 8 * 1024 * 1024; // 8 MB

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _doctorController = TextEditingController();
  final TextEditingController _facilityController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _documentType = 'lab_result';
  String? _documentDate;
  final List<PatientUploadFile> _files = <PatientUploadFile>[];

  @override
  void dispose() {
    _titleController.dispose();
    _doctorController.dispose();
    _facilityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime firstDate = DateTime(1980);
    final DateTime rawInitial = DateTime.tryParse(_documentDate ?? '') ?? now;
    final DateTime safeInitial = rawInitial.isBefore(firstDate)
        ? firstDate
        : (rawInitial.isAfter(now) ? now : rawInitial);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _documentDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _addValidatedFiles(List<PatientUploadFile> candidates) {
    int rejectedSize = 0;
    for (final PatientUploadFile item in candidates) {
      if (_files.length >= _maxFiles) break;
      if (item.sizeBytes > _maxFileBytes) {
        rejectedSize++;
        continue;
      }
      _files.add(item);
    }
    if (rejectedSize > 0 && mounted) {
      showCustomSnackBar(
        getTranslated('file_too_large_8mb', context) ??
            'Some files exceeded the 8 MB limit and were skipped.',
        context,
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _pickFromCamera() async {
    if (_files.length >= _maxFiles) {
      showCustomSnackBar(
        '${getTranslated('max_files_allowed', context) ?? 'Maximum files:'} $_maxFiles',
        context,
      );
      return;
    }
    try {
      final XFile? photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (photo == null) return;
      final int len = await photo.length();
      final Uint8List? bytes = kIsWeb ? await photo.readAsBytes() : null;
      final String ext =
          p.extension(photo.name).toLowerCase().replaceFirst('.', '');
      _addValidatedFiles(<PatientUploadFile>[
        PatientUploadFile(
          name: photo.name,
          path: photo.path,
          bytes: bytes,
          sizeBytes: len,
          extension: ext.isEmpty ? 'jpg' : ext,
        ),
      ]);
    } catch (_) {
      if (mounted) {
        showCustomSnackBar(
          getTranslated('something_went_wrong', context),
          context,
        );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    final int remaining = _maxFiles - _files.length;
    if (remaining <= 0) {
      showCustomSnackBar(
        '${getTranslated('max_files_allowed', context) ?? 'Maximum files:'} $_maxFiles',
        context,
      );
      return;
    }
    try {
      final List<XFile> picked = await ImagePicker().pickMultiImage(
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      final List<PatientUploadFile> items = <PatientUploadFile>[];
      for (final XFile img in picked.take(remaining)) {
        final int len = await img.length();
        final Uint8List? bytes = kIsWeb ? await img.readAsBytes() : null;
        final String ext =
            p.extension(img.name).toLowerCase().replaceFirst('.', '');
        items.add(
          PatientUploadFile(
            name: img.name,
            path: img.path,
            bytes: bytes,
            sizeBytes: len,
            extension: ext.isEmpty ? 'jpg' : ext,
          ),
        );
      }
      _addValidatedFiles(items);
    } catch (_) {
      if (mounted) {
        showCustomSnackBar(
          getTranslated('something_went_wrong', context),
          context,
        );
      }
    }
  }

  Future<void> _pickPdfOrFiles() async {
    final int remaining = _maxFiles - _files.length;
    if (remaining <= 0) {
      showCustomSnackBar(
        '${getTranslated('max_files_allowed', context) ?? 'Maximum files:'} $_maxFiles',
        context,
      );
      return;
    }
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: true,
        withData: kIsWeb,
      );
      if (result == null || result.files.isEmpty) return;
      final List<PatientUploadFile> items = <PatientUploadFile>[];
      for (final PlatformFile f in result.files.take(remaining)) {
        final String ext = (f.extension ??
                p.extension(f.name).replaceFirst('.', ''))
            .toLowerCase();
        items.add(
          PatientUploadFile(
            name: f.name,
            path: f.path,
            bytes: f.bytes,
            sizeBytes: f.size,
            extension: ext.isEmpty ? 'pdf' : ext,
          ),
        );
      }
      _addValidatedFiles(items);
    } catch (_) {
      if (mounted) {
        showCustomSnackBar(
          getTranslated('something_went_wrong', context),
          context,
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_files.isEmpty) {
      showCustomSnackBar(
        getTranslated('please_select_report_file', context) ??
            'Please attach at least one image or PDF file.',
        context,
      );
      return;
    }

    final bool ok =
        await Provider.of<PatientProfileController>(context, listen: false)
            .uploadDocument(
      title: _titleController.text.trim(),
      documentType: _documentType,
      doctorName: _doctorController.text.trim(),
      facilityName: _facilityController.text.trim(),
      documentDate: _documentDate,
      notes: _notesController.text.trim(),
      files: _files,
    );

    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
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
        initialChildSize: 0.88,
        maxChildSize: 0.95,
        minChildSize: 0.5,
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
                    Expanded(
                      child: Text(
                        getTranslated('upload_medical_report', context) ??
                            'Upload Medical Report',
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
                child: Form(
                  key: _formKey,
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                    children: <Widget>[
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated('report_title', context) ??
                                  'Report Title',
                          hintText: getTranslated('report_title_hint', context) ??
                              'e.g. CBC Blood Test, Chest X-Ray',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (String? v) {
                          if (v == null || v.trim().isEmpty) {
                            return getTranslated(
                                  'please_enter_report_title',
                                  context,
                                ) ??
                                'Please enter a report title';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        getTranslated('document_type', context) ??
                            'Document Type',
                        style: textBold.copyWith(
                          fontSize: Dimensions.fontSizeDefault,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: PatientProfileHelpers.documentTypes
                            .map(
                              (String t) => ChoiceChip(
                                avatar: Icon(
                                  PatientProfileHelpers.documentTypeIcon(t),
                                  size: 16,
                                  color: _documentType == t
                                      ? AppPalette.brandInk(context)
                                      : Theme.of(context).hintColor,
                                ),
                                label: Text(
                                  PatientProfileHelpers.documentTypeLabel(
                                    context,
                                    t,
                                  ),
                                ),
                                selected: _documentType == t,
                                selectedColor:
                                    AppPalette.primary.withValues(alpha: .18),
                                onSelected: (_) =>
                                    setState(() => _documentType = t),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Text(
                            '${getTranslated('attachments', context) ?? 'Attachments'} (${_files.length}/$_maxFiles)',
                            style: textBold.copyWith(
                              fontSize: Dimensions.fontSizeDefault,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'JPG, PNG, PDF (≤ 8MB)',
                            style: textRegular.copyWith(
                              fontSize: 11,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _PickerActionTile(
                              icon: Icons.photo_camera_rounded,
                              label: getTranslated('camera', context) ??
                                  'Camera',
                              onTap: _pickFromCamera,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PickerActionTile(
                              icon: Icons.photo_library_rounded,
                              label: getTranslated('gallery', context) ??
                                  'Gallery',
                              onTap: _pickFromGallery,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PickerActionTile(
                              icon: Icons.picture_as_pdf_rounded,
                              label: getTranslated('pick_pdf_file', context) ??
                                  'PDF / File',
                              onTap: _pickPdfOrFiles,
                            ),
                          ),
                        ],
                      ),
                      if (_files.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            for (int i = 0; i < _files.length; i++)
                              _SelectedFileChip(
                                file: _files[i],
                                onRemove: () =>
                                    setState(() => _files.removeAt(i)),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _doctorController,
                              decoration: InputDecoration(
                                labelText:
                                    getTranslated('doctor_name', context) ??
                                        'Doctor (Optional)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _facilityController,
                              decoration: InputDecoration(
                                labelText: getTranslated(
                                      'facility_name',
                                      context,
                                    ) ??
                                    'Lab / Hospital',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText:
                                getTranslated('document_date', context) ??
                                    'Report Date (Optional)',
                            prefixIcon: const Icon(Icons.calendar_today_rounded),
                            suffixIcon: _documentDate != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () =>
                                        setState(() => _documentDate = null),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _documentDate ??
                                (getTranslated('select_date', context) ??
                                    'Select date'),
                            style: textRegular.copyWith(
                              color: _documentDate == null
                                  ? Theme.of(context).hintColor
                                  : Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: getTranslated('notes', context) ?? 'Notes',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                  child: Consumer<PatientProfileController>(
                    builder: (BuildContext context, PatientProfileController c,
                        _) {
                      return SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: c.isUploadingDocument ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppPalette.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: c.isUploadingDocument
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.cloud_upload_rounded),
                          label: Text(
                            getTranslated('upload_report', context) ??
                                'Upload Report',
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
        },
      ),
    );
  }
}

class _PickerActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppPalette.tint(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.primary.withValues(alpha: .28)),
        ),
        child: Column(
          children: <Widget>[
            Icon(icon, color: AppPalette.brandInk(context), size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textMedium.copyWith(
                fontSize: 12,
                color: AppPalette.brandInk(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedFileChip extends StatelessWidget {
  final PatientUploadFile file;
  final VoidCallback onRemove;

  const _SelectedFileChip({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: file.isPdf || file.path == null
                  ? Container(
                      color: AppPalette.error.withValues(alpha: .1),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(
                            Icons.picture_as_pdf_rounded,
                            color: AppPalette.error,
                            size: 28,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            file.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: textRegular.copyWith(fontSize: 10),
                          ),
                        ],
                      ),
                    )
                  : kIsWeb && file.bytes != null
                      ? Image.memory(file.bytes!, fit: BoxFit.cover)
                      : Image.file(
                          File(file.path!),
                          fit: BoxFit.cover,
                          cacheWidth: 400,
                        ),
            ),
          ),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppPalette.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
