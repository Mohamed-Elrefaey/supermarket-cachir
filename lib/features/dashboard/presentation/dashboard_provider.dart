import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class DashboardMetrics {
  final int todaySales;
  final int todayInvoices;
  final int lowStockCount;
  final int openShifts;
  final int totalProducts;
  final List<DailySalesPoint> salesWeek;
  final List<DailySalesPoint> salesMonth;
  final List<Product> expiringSoon;

  const DashboardMetrics({
    this.todaySales = 0,
    this.todayInvoices = 0,
    this.lowStockCount = 0,
    this.openShifts = 0,
    this.totalProducts = 0,
    this.salesWeek = const [],
    this.salesMonth = const [],
    this.expiringSoon = const [],
  });
}

class DailySalesPoint {
  final String label;
  final int amount;

  const DailySalesPoint({required this.label, required this.amount});
}

class DashboardState {
  final DashboardMetrics? metrics;
  final bool isLoading;
  final String? error;

  const DashboardState({this.metrics, this.isLoading = false, this.error});
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final AppDatabase _db;
  StreamSubscription<void>? _sub;

  DashboardNotifier(this._db) : super(const DashboardState()) {
    load();
    // Drift's table-update stream emits on every insert/update/delete to
    // the listed tables — including cascade deletes from shift removal.
    // We refresh the metrics on each emission so the dashboard reflects
    // the latest data without any manual `ref.invalidate` from the
    // mutating code paths.
    _sub = _db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            _db.invoices,
            _db.shifts,
            _db.products,
            _db.stockBalances,
            _db.returns,
          ]),
        )
        .listen((_) {
          if (mounted) load();
        });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    // Show the full-screen spinner only on the very first load. Subsequent
    // refreshes keep the last-known metrics on screen until the new data
    // arrives so there's no flicker when a shift/invoice changes.
    if (state.metrics == null) {
      state = const DashboardState(isLoading: true);
    }
    try {
      final now = TimeUtils.egyptNow();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));
      int sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

      Future<int> scalar(String sql, [List<Variable> v = const []]) async {
        final row = await _db.customSelect(sql, variables: v).getSingle();
        return (row.data.values.first as int?) ?? 0;
      }

      // Today's sales + count (SQL aggregate).
      final todaySales = await scalar(
        'SELECT COALESCE(SUM(total),0) FROM invoices WHERE created_at>=? AND created_at<?',
        [Variable.withInt(sec(todayStart)), Variable.withInt(sec(todayEnd))],
      );
      final todayInvoices = await scalar(
        'SELECT COUNT(*) FROM invoices WHERE created_at>=? AND created_at<?',
        [Variable.withInt(sec(todayStart)), Variable.withInt(sec(todayEnd))],
      );

      final totalProducts = await scalar('SELECT COUNT(*) FROM products');
      final openShifts = await scalar(
        "SELECT COUNT(*) FROM shifts WHERE status='open'",
      );

      // Low stock: total units ≤ threshold. Products without an explicit
      // threshold fall back to the default (10), matching the inventory board.
      final lowStockCount = await scalar('''
        SELECT COUNT(*) FROM (
          SELECT p.id, COALESCE(p.low_stock_threshold, 10) AS th,
                 COALESCE(SUM(b.quantity_units), 0) AS q
          FROM products p
          LEFT JOIN stock_balances b ON b.product_id = p.id
          WHERE p.is_active = 1
          GROUP BY p.id
        ) WHERE q <= th
        ''');

      // Last 7 days — one grouped query.
      final weekFrom = DateTime(now.year, now.month, now.day - 6);
      final weekRows = await _db
          .customSelect(
            '''
        SELECT date(created_at,'unixepoch','localtime') AS d, COALESCE(SUM(total),0) AS t
        FROM invoices WHERE created_at>=? GROUP BY d
        ''',
            variables: [Variable.withInt(sec(weekFrom))],
            readsFrom: {_db.invoices},
          )
          .get();
      final weekMap = {
        for (final r in weekRows) r.read<String>('d'): r.read<int>('t'),
      };
      const weekday = [
        'الأحد',
        'الإثنين',
        'الثلاثاء',
        'الأربعاء',
        'الخميس',
        'الجمعة',
        'السبت',
      ];
      final weekSales = <DailySalesPoint>[];
      for (int i = 6; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day - i);
        final key =
            '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        weekSales.add(
          DailySalesPoint(
            label: weekday[day.weekday % 7],
            amount: weekMap[key] ?? 0,
          ),
        );
      }

      // Last 6 months — one grouped query.
      const monthNames = [
        'يناير',
        'فبراير',
        'مارس',
        'أبريل',
        'مايو',
        'يونيو',
        'يوليو',
        'أغسطس',
        'سبتمبر',
        'أكتوبر',
        'نوفمبر',
        'ديسمبر',
      ];
      final monthFrom = DateTime(now.year, now.month - 5, 1);
      final monthRows = await _db
          .customSelect(
            '''
        SELECT strftime('%Y-%m', created_at,'unixepoch','localtime') AS ym, COALESCE(SUM(total),0) AS t
        FROM invoices WHERE created_at>=? GROUP BY ym
        ''',
            variables: [Variable.withInt(sec(monthFrom))],
            readsFrom: {_db.invoices},
          )
          .get();
      final monthMap = {
        for (final r in monthRows) r.read<String>('ym'): r.read<int>('t'),
      };
      final monthSales = <DailySalesPoint>[];
      for (int i = 5; i >= 0; i--) {
        final m = DateTime(now.year, now.month - i, 1);
        final key = '${m.year}-${m.month.toString().padLeft(2, '0')}';
        monthSales.add(
          DailySalesPoint(
            label: monthNames[m.month - 1],
            amount: monthMap[key] ?? 0,
          ),
        );
      }

      // "قارب الانتهاء" window: expiry within 30 days (also captures anything
      // already expired, whose expiry date is in the past).
      final expiryThreshold = now.add(const Duration(days: 30));
      final expiringSoon =
          await (_db.select(_db.products)
                ..where(
                  (p) =>
                      p.expiryDate.isNotNull() &
                      p.expiryDate.isSmallerThanValue(expiryThreshold),
                )
                ..orderBy([
                  (p) => OrderingTerm(
                    expression: p.expiryDate,
                    mode: OrderingMode.asc,
                  ),
                ]))
              .get();

      state = DashboardState(
        metrics: DashboardMetrics(
          todaySales: todaySales,
          todayInvoices: todayInvoices,
          lowStockCount: lowStockCount,
          openShifts: openShifts,
          totalProducts: totalProducts,
          salesWeek: weekSales,
          salesMonth: monthSales,
          expiringSoon: expiringSoon,
        ),
      );
    } catch (e) {
      state = DashboardState(error: 'فشل تحميل البيانات: $e');
    }
  }
}

final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
      return DashboardNotifier(ref.watch(databaseProvider));
    });
