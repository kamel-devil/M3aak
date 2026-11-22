import 'package:flutter/material.dart';

/// Master Store design tokens: Metallic Steel Blue primary with Luxury Gold secondary
/// and frosted glass surfaces matched to the official Master Store logo.
class AppPalette {
  AppPalette._();

  // ── Brand (Metallic Steel Primary & Gold Secondary) ──────────────────────
  static const Color primary = Color(0xFF0E9F8E); // pharmacy teal
  static const Color primaryDeep = Color(0xFF0A6F6B); // deep teal
  static const Color primaryLight = Color(0xFF5FD8C6); // mint
  static const Color secondary = Color(0xFF2F8FEA); // clinical blue
  static const Color accent = Color(0xFFFF7A6B); // coral (offers / sale)

  // ── Status ───────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF28A745);
  static const Color warning = Color(0xFFED8936);
  static const Color error = Color(0xFFE53E3E);
  static const Color info = Color(0xFF3182CE);

  // ── Light surfaces ───────────────────────────────────────────────────────
  static const Color lightInk = Color(0xFF1E242B);
  static const Color lightInkSoft = Color(0xFF4A5568);
  static const Color lightHint = Color(0xFF718096);
  static const Color lightBgTop = Color(0xFFF7FAFC);
  static const Color lightBgMid = Color(0xFFEDF2F7);
  static const Color lightBgBottom = Color(0xFFE2E8F0);
  static const Color lightGlass = Color(0xFAFFFFFF); // 98% white
  static const Color lightGlassBorder = Color(0x264A5568); // Steel border
  static const Color lightTint = Color(0xFFEDF2F7); // Soft steel tint

  // ── Dark surfaces (Metallic Slate & Dark Steel) ──────────────────────────
  static const Color darkInk = Color(0xFFF7FAFC);
  static const Color darkInkSoft = Color(0xFFCBD5E0);
  static const Color darkHint = Color(0xFFA0AEC0);
  static const Color darkBgTop = Color(0xFF232832); // Steel slate top
  static const Color darkBgMid = Color(0xFF1A1E26);
  static const Color darkBgBottom = Color(0xFF14171F);
  static const Color darkGlass = Color(0xEB252B36); // Steel slate glass
  static const Color darkGlassBorder = Color(0x33C59B3F); // Gold subtle border
  static const Color darkTint = Color(0xFF1E242B);

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient brandGradient = LinearGradient(
    colors: [primaryLight, primary, primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient offerGradient = LinearGradient(
    colors: [Color(0xFFD8AF58), Color(0xFFC59B3F), Color(0xFF9A7426)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color glass(BuildContext context) =>
      isDark(context) ? darkGlass : lightGlass;

  static Color glassBorder(BuildContext context) =>
      isDark(context) ? darkGlassBorder : lightGlassBorder;

  /// Brand ink that stays readable on both themes (primaryDeep is invisible on dark backgrounds).
  static Color brandInk(BuildContext context) =>
      isDark(context) ? darkInk : primaryDeep;

  static Color tint(BuildContext context) =>
      isDark(context) ? darkTint : lightTint;

  static Color textHighlight(BuildContext context) =>
      isDark(context) ? secondary : primaryDeep;

  static List<BoxShadow> softShadow(BuildContext context) => [
        BoxShadow(
          color: isDark(context)
              ? Colors.black.withValues(alpha: .40)
              : primaryDeep.withValues(alpha: .15),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}
