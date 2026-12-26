import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/basewidget/custom_image_widget.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/controllers/patient_profile_controller.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/domain/models/patient_profile_model.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/patient_profile_helpers.dart';
import 'package:kk_thotix_m3aak/features/patient_profile/widgets/upload_document_sheet.dart';
import 'package:kk_thotix_m3aak/features/prescription/widgets/prescription_status_chip.dart';
import 'package:kk_thotix_m3aak/localization/language_constrants.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';
import 'package:kk_thotix_m3aak/utill/custom_themes.dart';
import 'package:kk_thotix_m3aak/utill/dimensions.dart';
import 'package:provider/provider.dart';

class ReportsPrescriptionsTabWidget extends StatelessWidget {
  final PatientProfileDetailModel detail;

  const ReportsPrescriptionsTabWidget({super.key, required this.detail});

  Future<void> _confirmDeleteDocument(
    BuildContext context,
    PatientDocumentModel doc,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          getTranslated('delete_document', ctx) ?? 'Delete Medical Report?',
        ),
        content: Text(doc.title),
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
    if (confirmed == true && context.mounted) {
      await Provider.of<PatientProfileController>(context, listen: false)
          .deleteDocument(doc.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PatientProfileController ctrl =
        Provider.of<PatientProfileController>(context, listen: false);

    return RefreshIndicator(
      onRefresh: ctrl.refreshCurrentDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => UploadDocumentSheet.show(context),
              icon: const Icon(Icons.upload_file_rounded, size: 20),
              label: Text(
                getTranslated('upload_medical_report', context) ??
                    'Upload Lab / Radiology Report',
                style: textBold.copyWith(color: Colors.white, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _HeaderRow(
            title: getTranslated('medical_reports_and_labs', context) ??
                'Medical Reports & Labs',
            count: detail.documents.length,
            color: AppPalette.info,
          ),
          const SizedBox(height: 10),
          if (detail.documents.isEmpty)
            GlassContainer(
              padding: const EdgeInsets.all(20),
              radius: 20,
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.folder_open_rounded,
                    size: 38,
                    color: AppPalette.brandInk(context).withValues(alpha: .6),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    getTranslated('no_medical_documents_yet', context) ??
                        'No lab results or radiology reports uploaded yet.',
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            )
          else
            ...detail.documents.map(
              (PatientDocumentModel doc) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DocumentCard(
                  document: doc,
                  onDelete: () => _confirmDeleteDocument(context, doc),
                ),
              ),
            ),
          const SizedBox(height: 14),
          _HeaderRow(
            title: getTranslated('m3aak_prescriptions', context) ??
                'M3aak Prescriptions',
            count: detail.prescriptions.length,
            color: AppPalette.success,
          ),
          const SizedBox(height: 10),
          if (detail.prescriptions.isEmpty)
            GlassContainer(
              padding: const EdgeInsets.all(20),
              radius: 20,
              child: Text(
                getTranslated('no_prescriptions_yet', context) ??
                    'No prescriptions yet.',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(color: Theme.of(context).hintColor),
              ),
            )
          else
            ...detail.prescriptions.map(
              (PatientPrescriptionSummaryModel rx) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PrescriptionSummaryCard(prescription: rx),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _HeaderRow({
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

class _DocumentCard extends StatelessWidget {
  final PatientDocumentModel document;
  final VoidCallback onDelete;

  const _DocumentCard({required this.document, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final Color typeColor =
        PatientProfileHelpers.documentTypeColor(document.documentType);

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
                  color: typeColor.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  PatientProfileHelpers.documentTypeIcon(document.documentType),
                  color: typeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      document.title,
                      style: textBold.copyWith(
                        fontSize: Dimensions.fontSizeLarge,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        PatientProfileHelpers.documentTypeLabel(
                          context,
                          document.documentType,
                        ),
                        style: textMedium.copyWith(
                          fontSize: 11,
                          color: typeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: getTranslated('delete', context) ?? 'Delete',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppPalette.error,
                  size: 20,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          if (document.doctorName != null ||
              document.facilityName != null ||
              document.documentDate != null) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: <Widget>[
                if (document.doctorName != null)
                  _MetaItem(
                    icon: Icons.medical_services_outlined,
                    text: document.doctorName!,
                  ),
                if (document.facilityName != null)
                  _MetaItem(
                    icon: Icons.local_hospital_outlined,
                    text: document.facilityName!,
                  ),
                if (document.documentDate != null)
                  _MetaItem(
                    icon: Icons.calendar_today_outlined,
                    text: PatientProfileHelpers.formatDateTime(
                      document.documentDate,
                      dateOnly: true,
                    ),
                  ),
              ],
            ),
          ],
          if (document.notes != null && document.notes!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              document.notes!,
              style: textRegular.copyWith(
                fontSize: 12.5,
                color: Theme.of(context).hintColor,
                height: 1.45,
              ),
            ),
          ],
          if (document.files.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: document.files.map((PatientDocumentFileModel f) {
                final String? url = f.url;
                if (f.isPdf) {
                  return InkWell(
                    onTap: url == null
                        ? null
                        : () => PatientProfileHelpers.openNetworkPdfViewer(
                              context,
                              url,
                              title: document.title,
                            ),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.error.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppPalette.error.withValues(alpha: .3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.picture_as_pdf_rounded,
                            color: AppPalette.error,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              f.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textMedium.copyWith(
                                fontSize: 12,
                                color: AppPalette.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return GestureDetector(
                  onTap: url == null
                      ? null
                      : () => PatientProfileHelpers.openImageViewer(
                            context,
                            url,
                            title: document.title,
                          ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: url == null
                        ? Container(
                            width: 82,
                            height: 82,
                            color: AppPalette.tint(context),
                            child: const Icon(Icons.image_not_supported_rounded),
                          )
                        : CustomImageWidget(
                            image: url,
                            width: 82,
                            height: 82,
                          ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrescriptionSummaryCard extends StatelessWidget {
  final PatientPrescriptionSummaryModel prescription;

  const _PrescriptionSummaryCard({required this.prescription});

  @override
  Widget build(BuildContext context) {
    final bool hasAdminNote = (prescription.adminNote ?? '').isNotEmpty;

    return GlassContainer(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${getTranslated('prescription', context) ?? 'Prescription'} #${prescription.id}',
                  style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                ),
              ),
              PrescriptionStatusChip(status: prescription.status),
            ],
          ),
          if (prescription.createdAt != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              PatientProfileHelpers.formatDateTime(prescription.createdAt),
              style: textRegular.copyWith(
                fontSize: 12,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
          if (hasAdminNote) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppPalette.tint(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppPalette.primary.withValues(alpha: .25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_pharmacy_rounded,
                        size: 16,
                        color: AppPalette.brandInk(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        getTranslated('pharmacist_response', context) ??
                            'Pharmacist Response',
                        style: textBold.copyWith(
                          fontSize: 12,
                          color: AppPalette.brandInk(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    prescription.adminNote!,
                    style: textRegular.copyWith(fontSize: 12.5, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
          if ((prescription.notes ?? '').isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              prescription.notes!,
              style: textRegular.copyWith(
                fontSize: 12.5,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
          if (prescription.imageUrls.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: prescription.imageUrls
                  .map(
                    (String url) => GestureDetector(
                      onTap: () => PatientProfileHelpers.openImageViewer(
                        context,
                        url,
                        title:
                            '${getTranslated('prescription', context) ?? 'Prescription'} #${prescription.id}',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: CustomImageWidget(
                          image: url,
                          width: 78,
                          height: 78,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: Theme.of(context).hintColor),
        const SizedBox(width: 4),
        Text(
          text,
          style: textRegular.copyWith(
            fontSize: 12,
            color: Theme.of(context).hintColor,
          ),
        ),
      ],
    );
  }
}
