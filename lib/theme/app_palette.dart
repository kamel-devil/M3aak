import 'package:flutter/material.dart';

/// M3aak brand design tokens: Deep Royal Purple (#2C0166 / #4B158C) primary
/// paired with Electric Logo Mint (#16E0B3) secondary and crisp frosted glass
/// surfaces matched to the official M3aak logo.
class AppPalette {
  AppPalette._();

  // ── Brand (M3aak Royal Purple Primary & Logo Mint Secondary) ─────────────
  static const Color primary = Color(0xFF4B158C); // royal purple primary
  static const Color primaryDeep = Color(0xFF2C0166); // exact logo deep purple
  static const Color primaryLight = Color(0xFF7B3FE4); // luminous violet
  static const Color secondary = Color(0xFF16E0B3); // exact logo mint cart
  static const Color accent = Color(0xFFFF5C77); // vibrant coral (offers / badges)

  // ── Status ───────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFE53E3E);
  static const Color info = Color(0xFF6366F1);

  // ── Light surfaces (Porcelain Lavender & Soft Mint Whisper) ──────────────
  static const Color lightInk = Color(0xFF1C1333);
  static const Color lightInkSoft = Color(0xFF4F4668);
  static const Color lightHint = Color(0xFF7B7394);
  static const Color lightBgTop = Color(0xFFFBF9FF);
  static const Color lightBgMid = Color(0xFFF4EEFF);
  static const Color lightBgBottom = Color(0xFFEAFBF7);
  static const Color lightGlass = Color(0xFAFFFFFF); // 98% crisp white
  static const Color lightGlassBorder = Color(0x244B158C); // subtle purple edge
  static const Color lightTint = Color(0xFFF3ECFF); // soft lavender tint

  // ── Dark surfaces (Deep Logo Obsidian Violet) ────────────────────────────
  static const Color darkInk = Color(0xFFF7F5FF);
  static const Color darkInkSoft = Color(0xFFCBBFE6);
  static const Color darkHint = Color(0xFF9A8EB8);
  static const Color darkBgTop = Color(0xFF1D0B3B);
  static const Color darkBgMid = Color(0xFF14072A);
  static const Color darkBgBottom = Color(0xFF0E051E);
  static const Color darkGlass = Color(0xEB221042);
  static const Color darkGlassBorder = Color(0x3316E0B3); // subtle mint border
  static const Color darkTint = Color(0xFF29134E);

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF6B21A8), primary, primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient offerGradient = LinearGradient(
    colors: [Color(0xFFFF6B8B), Color(0xFFFF4D6D), Color(0xFFD92D53)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color glass(BuildContext context) =>
      isDark(context) ? darkGlass : lightGlass;

  static Color glassBorder(BuildContext context) =>
      isDark(context) ? darkGlassBorder : lightGlassBorder;

  /// Brand ink that stays high-contrast on both light and dark themes.
  static Color brandInk(BuildContext context) =>
      isDark(context) ? secondary : primaryDeep;

  static Color tint(BuildContext context) =>
      isDark(context) ? darkTint : lightTint;

  static Color textHighlight(BuildContext context) =>
      isDark(context) ? secondary : primary;

  static List<BoxShadow> softShadow(BuildContext context) => [
        BoxShadow(
          color: isDark(context)
              ? Colors.black.withValues(alpha: .42)
              : primaryDeep.withValues(alpha: .14),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}
