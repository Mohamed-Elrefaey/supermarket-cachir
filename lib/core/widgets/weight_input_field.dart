import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:pos_supermarket/core/utils/weight_utils.dart';

/// Decimal kg input field. Use anywhere a weight product needs a quantity
/// or weight entry. Internally stores as kilograms (double) and reports
/// changes via [onChanged]. Validates positive value, ≤ [maxKg], ≤ 3
/// fractional digits.
class WeightInputField extends StatefulWidget {
  /// User-facing label, e.g. "الكمية (كجم)" or "الوزن المراد نقله (كجم)".
  final String label;

  /// Pre-fill value in kg (e.g. 1.500).
  final double? initialValueKg;

  /// Upper limit in kg. Inputs above this are flagged invalid.
  final double? maxKg;

  /// Called on every keystroke with the parsed kg value (0.0 when invalid).
  final ValueChanged<double> onChanged;

  /// Disable the field (read-only state).
  final bool enabled;

  /// Optional helper text shown under the field (e.g. "الحد الأقصى: 5.000 كجم").
  final String? helperText;

  const WeightInputField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initialValueKg,
    this.maxKg,
    this.enabled = true,
    this.helperText,
  });

  @override
  State<WeightInputField> createState() => _WeightInputFieldState();
}

class _WeightInputFieldState extends State<WeightInputField> {
  late final TextEditingController _ctrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.initialValueKg == null
          ? ''
          : widget.initialValueKg!.toStringAsFixed(3),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = null);
      widget.onChanged(0);
      return;
    }
    if (!isValidKgInput(trimmed)) {
      setState(() => _error = 'أدخل وزناً صحيحاً (3 خانات عشرية)');
      widget.onChanged(0);
      return;
    }
    final kg = double.parse(trimmed);
    if (widget.maxKg != null && kg > widget.maxKg!) {
      setState(
        () => _error = 'الحد الأقصى: ${widget.maxKg!.toStringAsFixed(3)} كجم',
      );
      widget.onChanged(kg);
      return;
    }
    setState(() => _error = null);
    widget.onChanged(kg);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      enabled: widget.enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      inputFormatters: [
        // Allow only digits + one period + up to 3 fractional digits.
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}')),
      ],
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      onChanged: _handleChanged,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: 'كجم',
        helperText: _error ?? widget.helperText,
        helperStyle: _error != null
            ? const TextStyle(color: Color(0xFFB91C1C))
            : null,
        border: const OutlineInputBorder(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}
