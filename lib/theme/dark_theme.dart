import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kk_thotix_m3aak/common/glass/glass_widgets.dart';
import 'package:kk_thotix_m3aak/theme/app_palette.dart';

ThemeData dark = ThemeData(
  fontFamily: 'SF-Pro-Rounded-Regular',
  primaryColor: AppPalette.secondary,
  brightness: Brightness.dark,
  highlightColor: const Color(0xFF230E45),
  hintColor: AppPalette.darkHint,
  cardColor: AppPalette.darkGlass,
  canvasColor: const Color(0xFF14072A),
  disabledColor: const Color(0xFF3A285C),
  dividerColor: const Color(0x1FFFFFFF),
  splashColor: Colors.transparent,

  // Routes paint the backdrop (see GlassPageTransitionsBuilder).
  scaffoldBackgroundColor: Colors.transparent,

  textTheme: const TextTheme(
    bodyLarge: TextStyle(color: AppPalette.darkInk),
    bodyMedium: TextStyle(color: AppPalette.darkInk),
    bodySmall: TextStyle(color: AppPalette.darkInkSoft),
    titleMedium: TextStyle(color: AppPalette.darkInkSoft),
  ),

  colorScheme: const ColorScheme.dark(
    primary: AppPalette.secondary,
    secondary: AppPalette.primaryLight,
    tertiary: AppPalette.warning,
    tertiaryContainer: Color(0xFF3E2270),
    surface: Color(0xFF1A0A35),
    onPrimary: Color(0xFF1A0538),
    onTertiaryContainer: AppPalette.success,
    primaryContainer: Color(0xFF3B1378),
    onSecondaryContainer: Color(0x91221042),
    outline: AppPalette.secondary,
    onTertiary: AppPalette.darkTint,
    secondaryContainer: Color(0xFF28124D),
    surfaceContainer: AppPalette.accent,
    onSecondary: AppPalette.accent,
    error: AppPalette.error,
    shadow: Color(0xFFE6DCFF),
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    foregroundColor: AppPalette.darkInk,
    iconTheme: IconThemeData(color: AppPalette.darkInk),
  ),

  cardTheme: CardThemeData(
    color: AppPalette.darkGlass,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppPalette.darkGlassBorder),
    ),
  ),

  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Color(0xFF190933),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  ),

  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFF190933),
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .06),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppPalette.darkGlassBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppPalette.darkGlassBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppPalette.secondary, width: 1.4),
    ),
  ),

  progressIndicatorTheme:
      const ProgressIndicatorThemeData(color: AppPalette.secondary),
  tabBarTheme: const TabBarThemeData(
    labelColor: AppPalette.secondary,
    indicatorColor: AppPalette.secondary,
    unselectedLabelColor: AppPalette.darkInkSoft,
    dividerColor: Colors.transparent,
  ),

  pageTransitionsTheme: const PageTransitionsTheme(builders: {
    TargetPlatform.android:
        GlassPageTransitionsBuilder(CupertinoPageTransitionsBuilder()),
    TargetPlatform.iOS:
        GlassPageTransitionsBuilder(CupertinoPageTransitionsBuilder()),
    TargetPlatform.fuchsia:
        GlassPageTransitionsBuilder(FadeForwardsPageTransitionsBuilder()),
  }),
);
