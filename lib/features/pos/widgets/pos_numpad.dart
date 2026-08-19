import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';

/// On-screen numeric keypad for the POS cashier screen. Used by the weight
/// entry sheet so cashiers on touchscreens don't have to bring up the OS
/// keyboard (which would steal focus from the barcode scanner).
class PosNumpad extends StatelessWidget {
  /// The current text shown on whatever field this pad feeds.
  final String value;

  /// Called whenever a tap mutates the value. Receives the new full string.
  final ValueChanged<String> onChanged;

  /// Disable inputs (e.g. while submitting).
  final bool enabled;

  /// If true, allows the decimal separator and caps fractional digits at 3.
  /// If false, the decimal button is disabled (integer-only mode).
  final bool allowDecimal;

  const PosNumpad({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.allowDecimal = true,
  });

  bool get _hasDot => value.contains('.');
  bool get _atMaxFractionalDigits {
    if (!_hasDot) return false;
    final frac = value.split('.').last;
    return frac.length >= 3;
  }

  void _appendDigit(String d) {
    if (_atMaxFractionalDigits) return;
    // Replace leading "0" unless we're in fractional mode
    if (value == '0') {
      onChanged(d);
      return;
    }
    onChanged(value + d);
  }

  void _appendDot() {
    if (!allowDecimal) return;
    if (_hasDot) return;
    if (value.isEmpty) {
      onChanged('0.');
      return;
    }
    onChanged('$value.');
  }

  void _backspace() {
    if (value.isEmpty) return;
    onChanged(value.substring(0, value.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(['1', '2', '3']),
        const SizedBox(height: 6),
        _row(['4', '5', '6']),
        const SizedBox(height: 6),
        _row(['7', '8', '9']),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _Key(
                label: '.',
                enabled: enabled && allowDecimal && !_hasDot,
                onTap: _appendDot,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Key(
                label: '0',
                enabled: enabled,
                onTap: () => _appendDigit('0'),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Key(
                icon: Icons.backspace_outlined,
                enabled: enabled && value.isNotEmpty,
                onTap: _backspace,
                accent: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _row(List<String> digits) {
    return Row(
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _Key(
              label: digits[i],
              enabled: enabled,
              onTap: () => _appendDigit(digits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _Key extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final bool enabled;
  final bool accent;
  final VoidCallback onTap;

  const _Key({
    this.label,
    this.icon,
    required this.enabled,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = !enabled
        ? const Color(0xFFF3F4F6)
        : accent
        ? VelocityColors.errorContainer
        : VelocityColors.surfaceContainerLowest;
    final fg = !enabled
        ? VelocityColors.onSurfaceVariant
        : accent
        ? VelocityColors.error
        : VelocityColors.onSurface;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: VelocityColors.outlineVariant),
          ),
          child: icon != null
              ? Icon(icon, size: 22, color: fg)
              : Text(
                  label!,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
        ),
      ),
    );
  }
}
