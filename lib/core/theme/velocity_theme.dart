import 'package:flutter/material.dart';

class VelocityColors {
  VelocityColors._();

  static bool _darkMode = false;

  /// Keeps the legacy Velocity design tokens in sync with the app theme.
  /// Widgets using these tokens rebuild when the Riverpod theme state changes.
  static void setDarkMode(bool value) => _darkMode = value;

  static const primary = Color(0xFF000000);
  static const primaryContainer = Color(0xFF131B2E);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onPrimaryContainer = Color(0xFF7C839B);

  static Color get secondary =>
      _darkMode ? const Color(0xFF66DDB0) : const Color(0xFF006C49);
  static Color get secondaryContainer =>
      _darkMode ? const Color(0xFF124B3A) : const Color(0xFF6CF8BB);
  static Color get onSecondary =>
      _darkMode ? const Color(0xFF04281F) : const Color(0xFFFFFFFF);
  static Color get onSecondaryContainer =>
      _darkMode ? const Color(0xFFA4F2D2) : const Color(0xFF00714D);

  static Color get surface =>
      _darkMode ? const Color(0xFF0F1720) : const Color(0xFFF8F9FF);
  static Color get surfaceContainerLowest =>
      _darkMode ? const Color(0xFF121C27) : const Color(0xFFFFFFFF);
  static Color get surfaceContainerLow =>
      _darkMode ? const Color(0xFF17222E) : const Color(0xFFEFF4FF);
  static Color get surfaceContainer =>
      _darkMode ? const Color(0xFF1B2734) : const Color(0xFFE5EEFF);
  static Color get surfaceContainerHigh =>
      _darkMode ? const Color(0xFF202D3B) : const Color(0xFFDCE9FF);
  static Color get surfaceContainerHighest =>
      _darkMode ? const Color(0xFF263544) : const Color(0xFFD3E4FE);
  static Color get surfaceDim =>
      _darkMode ? const Color(0xFF0B121A) : const Color(0xFFCBDBF5);

  static Color get onSurface =>
      _darkMode ? const Color(0xFFE6EDF5) : const Color(0xFF0B1C30);
  static Color get onSurfaceVariant =>
      _darkMode ? const Color(0xFFB4C1CE) : const Color(0xFF45464D);

  static Color get outline =>
      _darkMode ? const Color(0xFF7E8B99) : const Color(0xFF76777D);
  static Color get outlineVariant =>
      _darkMode ? const Color(0xFF3A4857) : const Color(0xFFC6C6CD);

  static Color get error =>
      _darkMode ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A);
  static Color get errorContainer =>
      _darkMode ? const Color(0xFF5F1717) : const Color(0xFFFFDAD6);
  static Color get onError =>
      _darkMode ? const Color(0xFF3A0606) : const Color(0xFFFFFFFF);

  static Color get warning =>
      _darkMode ? const Color(0xFFFFC46B) : const Color(0xFF8A4B00);
  static Color get warningContainer =>
      _darkMode ? const Color(0xFF4B2E08) : const Color(0xFFFEF3C7);
  static Color get onWarningContainer =>
      _darkMode ? const Color(0xFFFFE1B5) : const Color(0xFF78350F);

  /// Error red tuned for dark backgrounds (e.g. the side nav) — `error` is a
  /// dark red meant for light surfaces and reads with very low contrast on
  /// `primaryContainer`.
  static const errorOnDark = Color(0xFFFFB4AB);

  static Color get tertiaryFixedDim => warning;
  static Color get tertiaryFixed => warningContainer;
}

class VelocityTypography {
  VelocityTypography._();

  static const String fontFamily = 'NotoSansArabic';

  static const displayPrice = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.02,
    height: 56 / 48,
    fontFamily: fontFamily,
  );

  static const headlineLg = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 32 / 24,
    fontFamily: fontFamily,
  );

  static const headlineMd = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 28 / 20,
    fontFamily: fontFamily,
  );

  static const bodyLg = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 26 / 18,
    fontFamily: fontFamily,
  );

  static const bodyMd = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    fontFamily: fontFamily,
  );

  static const labelBold = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    fontFamily: fontFamily,
  );

  static const numericMono = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 24 / 18,
    fontFamily: 'IBM Plex Mono',
  );
}

class VelocityDims {
  VelocityDims._();

  static const marginEdge = 24.0;
  static const gridGap = 8.0;
  static const gutter = 12.0;
  static const touchTargetMin = 48.0;
  static const borderRadiusSm = 2.0;
  static const borderRadiusLg = 4.0;
  static const borderRadiusXl = 8.0;
  static const borderRadiusFull = 12.0;
}
