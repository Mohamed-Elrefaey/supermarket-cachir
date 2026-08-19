import 'package:pos_supermarket/data/db/daos/reports_dao.dart';

/// Local, offline forecasting using simple moving averages — no ML, no API.
class ForecastingService {
  /// Average daily sales (piastres) across [rows].
  static int avgDailySales(List<DailySalesRow> rows) {
    if (rows.isEmpty) return 0;
    final sum = rows.fold<int>(0, (s, r) => s + r.total);
    return sum ~/ rows.length;
  }

  /// Average sales per weekday (DateTime.weekday 1..7 → avg piastres).
  static Map<int, int> weekdayPattern(List<DailySalesRow> rows) {
    final byDay = <int, List<int>>{};
    for (final r in rows) {
      byDay.putIfAbsent(r.date.weekday, () => []).add(r.total);
    }
    return byDay.map(
      (k, v) => MapEntry(
        k,
        v.isEmpty ? 0 : v.fold<int>(0, (s, x) => s + x) ~/ v.length,
      ),
    );
  }

  /// Days until a stock level depletes at [avgDailyUnits] per day.
  /// Returns 999 when the sell rate is ~0 (effectively "never").
  static int daysUntilDepletion(int currentUnits, double avgDailyUnits) {
    if (avgDailyUnits <= 0) return 999;
    return (currentUnits / avgDailyUnits).floor();
  }
}
