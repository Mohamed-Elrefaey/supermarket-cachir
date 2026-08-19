import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/features/pos/presentation/pos_theme_provider.dart';

/// Colors for the POS (cashier) screen only. Light mode keeps the screen's
/// original look; dark mode matches Pharma Cachir's cashier-screen palette
/// (لوحة داكنة فاخرة) so both apps feel like the same product family.
class PosPalette {
  final bool isDark;
  const PosPalette(this.isDark);

  /// Convenience constructor that reads the current POS theme-mode provider.
  factory PosPalette.of(WidgetRef ref) =>
      PosPalette(ref.watch(posDarkModeProvider));

  // Backgrounds
  Color get scaffoldBg =>
      isDark ? const Color(0xFF0F1923) : const Color(0xFFF8F9FF);
  Color get surface => isDark ? const Color(0xFF1A2635) : Colors.white;
  Color get surfaceRaised =>
      isDark ? const Color(0xFF223146) : const Color(0xFFFAFAFB);

  // Borders
  Color get border =>
      isDark ? const Color(0xFF243349) : const Color(0xFFE5E7EB);
  Color get borderStrong =>
      isDark ? const Color(0xFF31445E) : const Color(0xFFD1D5DB);

  // Text
  Color get textPrimary =>
      isDark ? const Color(0xFFEDF2F7) : const Color(0xFF111827);
  Color get textSecondary =>
      isDark ? const Color(0xFF9FB0C3) : const Color(0xFF6B7280);
  Color get textMuted =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

  // Accents
  Color get primary =>
      isDark ? const Color(0xFF00C896) : const Color(0xFF16A34A);
  Color get onPrimary => isDark ? const Color(0xFF04281F) : Colors.white;
  Color get danger =>
      isDark ? const Color(0xFFF31260) : const Color(0xFFEF4444);
  Color get warning =>
      isDark ? const Color(0xFFF5A524) : const Color(0xFFF59E0B);
}
