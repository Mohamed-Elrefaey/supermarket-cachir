/// Parser for the price/weight barcodes printed by the standalone electronic
/// scale.
///
/// Re-verified character-by-character against six real barcodes. The scale
/// code field is 6 digits wide (positions 1–6, 0-indexed), zero-padded:
///
///   2 000007 00200 5
///   │ └────┘ └───┘ └ EAN-13 check digit
///   │ 6-dig  grams
///   └ prefix "2"
///
/// Layout (standard 13-digit EAN-13):
///   • position 0      : prefix, always '2'
///   • positions 1..6  : 6-digit scale code field, zero-padded (e.g. "000007")
///   • positions 7..11 : 5-digit weight in grams (e.g. "00200" = 200 g)
///   • position 12     : EAN-13 check digit
///
/// The owner programmes the scale with a short numeric code (e.g. 7, 81).
/// The scale zero-pads it to 6 digits in the barcode. We store the full
/// 6-digit string ("000007") and display the de-padded form ("7") to the owner.
///
/// Price is NEVER read from the barcode — computed from the product's
/// stored price-per-kg.
class ScaleBarcodeResult {
  /// 6-digit zero-padded scale code matching `products.scaleCode` (e.g. "000007").
  final String scaleCode;

  /// Weight in grams as encoded in the barcode.
  final int weightGrams;

  ScaleBarcodeResult({required this.scaleCode, required this.weightGrams});

  /// Weight in kilograms (grams / 1000).
  double get weightKg => weightGrams / 1000.0;

  @override
  String toString() =>
      'ScaleBarcodeResult(code: $scaleCode, grams: $weightGrams)';
}

class ScaleBarcodeParser {
  ScaleBarcodeParser._();

  /// Prefix that marks an in-store scale (weight/price) barcode.
  static const String prefix = '2';

  /// Returns a [ScaleBarcodeResult] if [raw] is a valid 13-digit, prefix-'2',
  /// check-digit-correct scale barcode; otherwise `null`.
  static ScaleBarcodeResult? tryParse(String raw) {
    final code = raw.trim();

    if (code.length != 13) return null;
    if (!code.startsWith(prefix)) return null;
    if (!RegExp(r'^\d{13}$').hasMatch(code)) return null;
    if (!_isValidEan13(code)) return null;

    final scaleCode = code.substring(1, 7); // 6-digit field, positions 1..6
    final grams = int.parse(
      code.substring(7, 12),
    ); // 5-digit weight, positions 7..11

    return ScaleBarcodeResult(scaleCode: scaleCode, weightGrams: grams);
  }

  /// Normalize owner input to the 6-digit zero-padded storage format.
  /// e.g. "7" → "000007", "81" → "000081"
  static String normalizeCode(String input) {
    final digits = input.replaceAll(RegExp(r'[^\d]'), '');
    return digits.padLeft(6, '0');
  }

  /// Strip leading zeros for human-readable display.
  /// e.g. "000007" → "7", "000081" → "81"
  static String displayCode(String storedCode) {
    final n = int.tryParse(storedCode);
    if (n == null) return storedCode;
    return n.toString();
  }

  /// Standard EAN-13 check-digit validation over all 13 digits.
  static bool _isValidEan13(String code) {
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final d = code.codeUnitAt(i) - 0x30;
      sum += (i.isEven) ? d : d * 3;
    }
    final check = (10 - (sum % 10)) % 10;
    return check == (code.codeUnitAt(12) - 0x30);
  }
}
