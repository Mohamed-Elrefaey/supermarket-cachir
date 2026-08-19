import 'package:intl/intl.dart';

class WeightUtils {
  WeightUtils._();

  static final NumberFormat _formatter = NumberFormat('#,##0.000', 'ar');

  static String format(int grams) {
    final kg = grams / 1000.0;
    return '${_formatter.format(kg)} كجم';
  }

  static String formatShort(int grams) {
    final kg = grams / 1000.0;
    final f = NumberFormat('#,##0.000', 'ar');
    return '${f.format(kg)} كجم';
  }

  static int fromDouble(double kg) => (kg * 1000).round();

  static double toDouble(int grams) => grams / 1000.0;

  static int parse(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^\d.]'), '');
    final doubleValue = double.tryParse(cleaned) ?? 0;
    return (doubleValue * 1000).round();
  }
}

// ─── Top-level helpers (per spec, used by screens without importing the class)

/// Convert user input (kg) to storage (grams).
int kgToGrams(double kg) => (kg * 1000).round();

/// Convert storage (grams) to display (kg).
double gramsToKg(int grams) => grams / 1000.0;

/// Format grams as a display string with 3 decimal places — "X.XXX كجم".
String formatWeight(int grams) => '${(grams / 1000).toStringAsFixed(3)} كجم';

/// Format price-per-kilogram from piastres → "XX.XX ج.م/كجم".
String formatPricePerKg(int piastres) =>
    '${(piastres / 100).toStringAsFixed(2)} ج.م/كجم';

/// Line total in piastres for a weight line: kg × price-per-kg.
int weightLineTotal(int grams, int pricePerKgPiastres) =>
    ((grams / 1000) * pricePerKgPiastres).round();

/// Validate that [input] is a positive decimal with ≤ 3 fractional digits.
bool isValidKgInput(String input) {
  final value = double.tryParse(input);
  if (value == null || value <= 0) return false;
  final parts = input.split('.');
  return parts.length <= 2 && (parts.length == 1 || parts[1].length <= 3);
}
