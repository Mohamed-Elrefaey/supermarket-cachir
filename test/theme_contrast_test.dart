import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance
      ? foregroundLuminance
      : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance
      ? backgroundLuminance
      : foregroundLuminance;
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectReadable(Color foreground, Color background, String label) {
  expect(
    _contrastRatio(foreground, background),
    greaterThanOrEqualTo(4.5),
    reason: '$label must meet the WCAG AA contrast ratio',
  );
}

void main() {
  for (final isDark in [false, true]) {
    test('Velocity theme text contrast is readable in '
        '${isDark ? 'dark' : 'light'} mode', () {
      VelocityColors.setDarkMode(isDark);

      for (final surface in [
        VelocityColors.surface,
        VelocityColors.surfaceContainerLowest,
        VelocityColors.surfaceContainerLow,
        VelocityColors.surfaceContainerHigh,
      ]) {
        _expectReadable(
          VelocityColors.onSurface,
          surface,
          'Primary text on surface',
        );
        _expectReadable(
          VelocityColors.onSurfaceVariant,
          surface,
          'Secondary text on surface',
        );
      }

      _expectReadable(
        VelocityColors.onSecondary,
        VelocityColors.secondary,
        'Button text',
      );
      _expectReadable(
        VelocityColors.onSecondaryContainer,
        VelocityColors.secondaryContainer,
        'Selected control text',
      );
      _expectReadable(
        VelocityColors.onError,
        VelocityColors.error,
        'Destructive button text',
      );
      _expectReadable(
        VelocityColors.error,
        VelocityColors.surface,
        'Error text',
      );
      _expectReadable(
        VelocityColors.onWarningContainer,
        VelocityColors.warningContainer,
        'Warning text',
      );

      VelocityColors.setDarkMode(false);
    });
  }
}
