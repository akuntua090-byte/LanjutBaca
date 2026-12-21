import 'package:flutter/material.dart';

import '../models/reading_entry.dart';

class AppColors {
  const AppColors._();

  // Brand & Core Palette (LanjutBaca)
  static const Color tinta = Color(0xFF16142B);
  static const Color tintaPudar = Color(0xFF5A5676);
  static const Color kertas = Color(0xFFFBFAFD);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color nila = Color(0xFF5B3DF5);
  static const Color nilaSoft = Color(0xFFF1EFFA);
  static const Color nilaBorder = Color(0xFFDCD7F5);
  static const Color hairline = Color(0xFFE6E3F0);
  static const Color skeleton = Color(0xFFECEAF3);

  // Sticky Index Tab Colors
  static const Color tabPink = Color(0xFFFF4D7D);
  static const Color tabYellow = Color(0xFFFFA415);
  static const Color tabGreen = Color(0xFF00B589);

  // Semantic accents
  static const Color danger = Color(0xFFC6285A);
  static const Color dangerBorder = Color(0xFFF2CDD8);
  static const Color dangerSoft = Color(0xFFFFF5F8);
  static const Color successBg = Color(0xFFE6F8F3);
  static const Color successText = Color(0xFF008A68);
  static const Color starBg = Color(0xFFFFF4DE);

  // Dark Mode Palette
  static const Color darkCanvas = Color(0xFF121024);
  static const Color darkSurface = Color(0xFF1B1834);
  static const Color darkSurfaceAlt = Color(0xFF252145);
  static const Color darkInk = Color(0xFFF5F4FA);
  static const Color darkInkMuted = Color(0xFFA9A4C4);
  static const Color darkHairline = Color(0xFF2E2A4F);
  static const Color darkNila = Color(0xFF7B61FF);

  static Color forStatus(ReadingStatus status) {
    switch (status) {
      case ReadingStatus.wantToRead:
        return tabPink;
      case ReadingStatus.reading:
        return tabYellow;
      case ReadingStatus.finished:
        return tabGreen;
    }
  }

  static Color onStatus(ReadingStatus status) {
    switch (status) {
      case ReadingStatus.wantToRead:
        return Colors.white;
      case ReadingStatus.reading:
        return tinta;
      case ReadingStatus.finished:
        return Colors.white;
    }
  }
}

class AppPalette {
  const AppPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceSoft,
    required this.ink,
    required this.inkMuted,
    required this.hairline,
    required this.nila,
    required this.nilaSoft,
    required this.nilaBorder,
    required this.skeleton,
    required this.heroBg,
    required this.segmentActiveBg,
    required this.segmentActiveFg,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceSoft;
  final Color ink;
  final Color inkMuted;
  final Color hairline;
  final Color nila;
  final Color nilaSoft;
  final Color nilaBorder;
  final Color skeleton;
  final Color heroBg;
  final Color segmentActiveBg;
  final Color segmentActiveFg;

  static const AppPalette light = AppPalette(
    isDark: false,
    canvas: AppColors.kertas,
    surface: AppColors.surface,
    surfaceSoft: AppColors.nilaSoft,
    ink: AppColors.tinta,
    inkMuted: AppColors.tintaPudar,
    hairline: AppColors.hairline,
    nila: AppColors.nila,
    nilaSoft: AppColors.nilaSoft,
    nilaBorder: AppColors.nilaBorder,
    skeleton: AppColors.skeleton,
    heroBg: AppColors.tinta,
    segmentActiveBg: AppColors.tinta,
    segmentActiveFg: Colors.white,
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    canvas: AppColors.darkCanvas,
    surface: AppColors.darkSurface,
    surfaceSoft: AppColors.darkSurfaceAlt,
    ink: AppColors.darkInk,
    inkMuted: AppColors.darkInkMuted,
    hairline: AppColors.darkHairline,
    nila: AppColors.darkNila,
    nilaSoft: AppColors.darkSurfaceAlt,
    nilaBorder: Color(0xFF3E386B),
    skeleton: Color(0xFF282447),
    heroBg: Color(0xFF1F1C3D),
    segmentActiveBg: AppColors.darkNila,
    segmentActiveFg: Colors.white,
  );
}

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light;
}

class AppRadii {
  const AppRadii._();

  static const double cover = 4;
  static const double card = 16;
  static const double sheet = 24;
  static const double pill = 999;
}

class AppTheme {
  const AppTheme._();

  static TextStyle displayHeadline(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 32,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.96, // -3% tracking
      height: 1.1,
      color: color ?? context.palette.ink,
    );
  }

  static TextStyle pageTitle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
      height: 1.12,
      color: color ?? context.palette.ink,
    );
  }

  static TextStyle sectionTitle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 19,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: 1.25,
      color: color ?? context.palette.ink,
    );
  }

  static TextStyle body(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: color ?? context.palette.ink,
    );
  }

  static TextStyle meta(BuildContext context, {Color? color}) {
    return TextStyle(
      fontFamily: 'Poppins',
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      height: 1.35,
      color: color ?? context.palette.inkMuted,
    );
  }

  static ThemeData light() => _build(Brightness.light, AppPalette.light);
  static ThemeData dark() => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final baseScheme = brightness == Brightness.light
        ? ColorScheme.light(
            primary: p.nila,
            onPrimary: Colors.white,
            secondary: p.ink,
            onSecondary: Colors.white,
            surface: p.surface,
            onSurface: p.ink,
            error: AppColors.danger,
            onError: Colors.white,
            outline: p.hairline,
          )
        : ColorScheme.dark(
            primary: p.nila,
            onPrimary: Colors.white,
            secondary: p.ink,
            onSecondary: p.canvas,
            surface: p.surface,
            onSurface: p.ink,
            error: const Color(0xFFFF6B97),
            onError: AppColors.tinta,
            outline: p.hairline,
          );

    const poppinsFamily = 'Poppins';
    final baseText = (brightness == Brightness.light
            ? ThemeData.light().textTheme
            : ThemeData.dark().textTheme)
        .apply(
      fontFamily: poppinsFamily,
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.canvas,
      fontFamily: poppinsFamily,
      textTheme: baseText,
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
      fontFamily: 'Poppins',
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: p.ink,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: p.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: BorderSide(color: p.nila, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        hintStyle: TextStyle(
      fontFamily: 'Poppins',
          fontSize: 15,
          color: p.inkMuted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.nila,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.nila.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.9),
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          textStyle: TextStyle(
      fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          backgroundColor: p.surface,
          minimumSize: const Size(48, 52),
          side: BorderSide(color: p.ink, width: 1.15),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          textStyle: TextStyle(
      fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.nila,
          minimumSize: const Size(48, 48),
          textStyle: TextStyle(
      fontFamily: 'Poppins',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.nila;
          return p.hairline;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        elevation: 12,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.tinta,
        contentTextStyle: TextStyle(
      fontFamily: 'Poppins',
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
