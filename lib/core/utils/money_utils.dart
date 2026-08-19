import 'package:intl/intl.dart';

class MoneyUtils {
  MoneyUtils._();

  static final NumberFormat _formatter = NumberFormat('#,##0.00', 'ar');

  static String format(int piastres) {
    final pounds = piastres / 100.0;
    return 'ج.م ${_formatter.format(pounds)}';
  }

  static String formatShort(int piastres) {
    final pounds = piastres / 100.0;
    final f = NumberFormat('#,##0.00', 'ar');
    return '${f.format(pounds)} ج.م';
  }

  static int fromDouble(double pounds) {
    return (pounds * 100).round();
  }

  static double toDouble(int piastres) {
    return piastres / 100.0;
  }

  static int parse(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^\d.]'), '');
    final doubleValue = double.tryParse(cleaned) ?? 0;
    return (doubleValue * 100).round();
  }

  static String formatInvoice(int piastres) {
    final pounds = piastres / 100.0;
    final f = NumberFormat('#,##0.00', 'ar');
    return '${f.format(pounds)}';
  }
}
