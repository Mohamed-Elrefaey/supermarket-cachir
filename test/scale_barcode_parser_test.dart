import 'package:flutter_test/flutter_test.dart';
import 'package:pos_supermarket/core/utils/scale_barcode_parser.dart';

void main() {
  group('ScaleBarcodeParser', () {
    test('parses all 6 real scale barcodes correctly (6-digit code)', () {
      final cases = [
        ('2000001002001', '000001', 200, 0.200),
        ('2000001001004', '000001', 100, 0.100),
        ('2000007002005', '000007', 200, 0.200),
        ('2000007001053', '000007', 105, 0.105),
        ('2000081001307', '000081', 130, 0.130),
        ('2000081002502', '000081', 250, 0.250),
      ];

      for (final (barcode, expectedCode, expectedGrams, expectedKg) in cases) {
        final result = ScaleBarcodeParser.tryParse(barcode);
        expect(result, isNotNull, reason: 'should parse $barcode');
        expect(result!.scaleCode, expectedCode,
            reason: 'code mismatch for $barcode');
        expect(result.weightGrams, expectedGrams,
            reason: 'grams mismatch for $barcode');
        expect(result.weightKg, closeTo(expectedKg, 0.001),
            reason: 'kg mismatch for $barcode');
      }
    });

    test('rejects wrong length', () {
      expect(ScaleBarcodeParser.tryParse('200000100200'), isNull);   // 12 digits
      expect(ScaleBarcodeParser.tryParse('20000010020011'), isNull); // 14 digits
      expect(ScaleBarcodeParser.tryParse(''), isNull);
    });

    test('rejects wrong prefix', () {
      expect(ScaleBarcodeParser.tryParse('1000001002001'), isNull); // prefix '1'
      expect(ScaleBarcodeParser.tryParse('3000001002001'), isNull); // prefix '3'
    });

    test('rejects bad EAN-13 checksum', () {
      expect(ScaleBarcodeParser.tryParse('2000001002009'), isNull); // digit 13 wrong
      expect(ScaleBarcodeParser.tryParse('2000007002000'), isNull); // digit 13 wrong
    });

    test('rejects non-numeric input', () {
      expect(ScaleBarcodeParser.tryParse('200000100200X'), isNull);
      expect(ScaleBarcodeParser.tryParse('ABCDEFGHIJKLM'), isNull);
    });
  });

  group('ScaleBarcodeParser.normalizeCode', () {
    test('pads short input to 6 digits', () {
      expect(ScaleBarcodeParser.normalizeCode('7'), '000007');
      expect(ScaleBarcodeParser.normalizeCode('81'), '000081');
      expect(ScaleBarcodeParser.normalizeCode('1'), '000001');
      expect(ScaleBarcodeParser.normalizeCode('000007'), '000007');
    });

    test('strips non-digit characters before padding', () {
      expect(ScaleBarcodeParser.normalizeCode(' 7 '), '000007');
      expect(ScaleBarcodeParser.normalizeCode('7abc'), '000007');
    });
  });

  group('ScaleBarcodeParser.displayCode', () {
    test('strips leading zeros for human display', () {
      expect(ScaleBarcodeParser.displayCode('000007'), '7');
      expect(ScaleBarcodeParser.displayCode('000081'), '81');
      expect(ScaleBarcodeParser.displayCode('000001'), '1');
      expect(ScaleBarcodeParser.displayCode('000000'), '0');
      expect(ScaleBarcodeParser.displayCode('100000'), '100000');
    });
  });
}
