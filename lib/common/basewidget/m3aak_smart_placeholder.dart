import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';

/// Categorized dosage / product form inferred strictly from the product name
/// so missing-image SKUs display a clean, medically accurate M3aak branded card
/// instead of a broken gray icon (with zero risk of wrong-dosage box photos).
enum PharmacyPlaceholderKind {
  tablets,
  syrup,
  injection,
  skincare,
  momBaby,
  vitamins,
  general,
}

class M3aakSmartPlaceholder extends StatelessWidget {
  final String? productName;
  final double? width;
  final double? height;

  const M3aakSmartPlaceholder({
    super.key,
    this.productName,
    this.width,
    this.height,
  });

  static PharmacyPlaceholderKind inferKind(String? rawName) {
    final String n = (rawName ?? '').trim().toLowerCase();
    if (n.isEmpty) return PharmacyPlaceholderKind.general;
    if (RegExp(
      r'سيروم|كريم|جل|غسول|شامبو|بلسم|لوشن|صن|واقي|مرطب|تونر|ماسك|صابون|cream|serum|shampoo|lotion|wash|gel|sun|cleanser',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.skincare;
    }
    if (RegExp(
      r'حفاض|بامبرز|لبن|حليب|اطفال|أطفال|بيبي|baby|diaper|milk|formula',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.momBaby;
    }
    if (RegExp(
      r'فيتامين|زنك|حديد|كالسيوم|اوميجا|أوميجا|مكمل|vitamin|omega|zinc|calcium',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.vitamins;
    }
    if (RegExp(
      r'امبول|أمبول|فيال|حقن|سرنج|amp|vial|inj',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.injection;
    }
    if (RegExp(
      r'شراب|معلق|سيرب|نقط|قطره|قطرة|بخاخ|اسبراي|syrup|drops|spray|susp',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.syrup;
    }
    if (RegExp(
      r'اقراص|أقراص|قرص|كبسول|فوار|شريط|لبوس|تحاميل|tab|cap|eff|supp',
    ).hasMatch(n)) {
      return PharmacyPlaceholderKind.tablets;
    }
    return PharmacyPlaceholderKind.general;
  }

  static IconData iconFor(PharmacyPlaceholderKind kind) {
    switch (kind) {
      case PharmacyPlaceholderKind.tablets:
        return Icons.medication_rounded;
      case PharmacyPlaceholderKind.syrup:
        return Icons.water_drop_rounded;
      case PharmacyPlaceholderKind.injection:
        return Icons.vaccines_rounded;
      case PharmacyPlaceholderKind.skincare:
        return Icons.spa_rounded;
      case PharmacyPlaceholderKind.momBaby:
        return Icons.child_care_rounded;
      case PharmacyPlaceholderKind.vitamins:
        return Icons.bolt_rounded;
      case PharmacyPlaceholderKind.general:
        return Icons.local_pharmacy_rounded;
    }
  }

  static String labelFor(PharmacyPlaceholderKind kind, {required bool isArabic}) {
    switch (kind) {
      case PharmacyPlaceholderKind.tablets:
        return isArabic ? 'أقراص وكبسولات' : 'Tablets';
      case PharmacyPlaceholderKind.syrup:
        return isArabic ? 'شراب ونقط' : 'Syrup / Drops';
      case PharmacyPlaceholderKind.injection:
        return isArabic ? 'حقن وأمبولات' : 'Injection';
      case PharmacyPlaceholderKind.skincare:
        return isArabic ? 'عناية وتجميل' : 'Care';
      case PharmacyPlaceholderKind.momBaby:
        return isArabic ? 'أم وطفل' : 'Mom & Baby';
      case PharmacyPlaceholderKind.vitamins:
        return isArabic ? 'فيتامينات' : 'Vitamins';
      case PharmacyPlaceholderKind.general:
        return isArabic ? 'معاك صيدلية' : 'M3aak';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isArabic = Directionality.of(context) == TextDirection.rtl;
    final PharmacyPlaceholderKind kind = inferKind(productName);
    final IconData icon = iconFor(kind);
    final String label = labelFor(kind, isArabic: isArabic);

    final Color bgStart = isDark ? const Color(0xFF231044) : const Color(0xFFF5F0FF);
    final Color bgEnd = isDark ? const Color(0xFF142A2E) : const Color(0xFFEAFBF6);
    final Color circleBg = isDark
        ? AppPalette.primary.withValues(alpha: 0.45)
        : AppPalette.primary.withValues(alpha: 0.10);
    final Color iconColor = isDark ? AppPalette.secondary : AppPalette.primary;
    final Color labelColor = isDark
        ? Colors.white.withValues(alpha: 0.80)
        : AppPalette.primary.withValues(alpha: 0.78);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double boxW = (width != null && width!.isFinite)
            ? width!
            : (constraints.maxWidth.isFinite ? constraints.maxWidth : 120);
        final double boxH = (height != null && height!.isFinite)
            ? height!
            : (constraints.maxHeight.isFinite ? constraints.maxHeight : 120);
        final double minSide = boxW < boxH ? boxW : boxH;
        final bool compact = minSide < 84;
        final double circleSize = (minSide * (compact ? 0.56 : 0.40)).clamp(26.0, 62.0);
        final double iconSize = (circleSize * 0.56).clamp(16.0, 34.0);

        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[bgStart, bgEnd],
            ),
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(compact ? 4 : 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: circleSize,
                    height: circleSize,
                    decoration: BoxDecoration(
                      color: circleBg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppPalette.secondary.withValues(alpha: isDark ? 0.35 : 0.45),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(icon, size: iconSize, color: iconColor),
                  ),
                  if (!compact) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: minSide > 130 ? 11.5 : 10,
                        fontWeight: FontWeight.w700,
                        color: labelColor,
                        height: 1.1,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
