import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/reports/model/report_period.dart';

/// The period selected in the shared time-period bar. Every tab reads this.
final reportPeriodProvider = StateProvider<ReportPeriod>(
  (ref) => ReportPeriod.preset(PeriodKind.month),
);

// ─── Sales (Tab 1) ───────────────────────────────────────────────────────────

/// Per-day sales rows for the current period.
final salesByDayProvider = FutureProvider.autoDispose<List<DailySalesRow>>((
  ref,
) {
  final period = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).salesByDay(period.from, period.to);
});

/// Totals for the current period.
final salesTotalsProvider = FutureProvider.autoDispose<SalesTotals>((ref) {
  final period = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).salesTotals(period.from, period.to);
});

/// Totals for the previous equivalent period (for the comparison arrows).
final salesTotalsPrevProvider = FutureProvider.autoDispose<SalesTotals>((ref) {
  final prev = ref.watch(reportPeriodProvider).previousEquivalent;
  return ref.watch(reportsDaoProvider).salesTotals(prev.from, prev.to);
});

/// Hourly buckets for the heatmap.
final salesByHourProvider = FutureProvider.autoDispose<List<HourlySalesRow>>((
  ref,
) {
  final period = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).salesByHour(period.from, period.to);
});

// ─── Profit (Tab 2) ──────────────────────────────────────────────────────────

final profitLossProvider = FutureProvider.autoDispose<ProfitReport>((ref) {
  final p = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).profitLoss(p.from, p.to);
});

final productProfitsProvider =
    FutureProvider.autoDispose<List<ProductProfitRow>>((ref) {
      final p = ref.watch(reportPeriodProvider);
      return ref.watch(reportsDaoProvider).productProfits(p.from, p.to);
    });

// ─── Products (Tab 3) ────────────────────────────────────────────────────────

final productSalesProvider = FutureProvider.autoDispose<List<ProductSalesRow>>((
  ref,
) {
  final p = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).productSales(p.from, p.to);
});

// ─── Inventory (Tab 4) ───────────────────────────────────────────────────────

final inventorySummaryProvider = FutureProvider.autoDispose<InventorySummary>((
  ref,
) {
  return ref.watch(reportsDaoProvider).inventorySummary();
});

final stockAlertsProvider = FutureProvider.autoDispose<StockAlerts>((ref) {
  return ref.watch(reportsDaoProvider).stockAlerts();
});

final movementSummaryProvider =
    FutureProvider.autoDispose<List<MovementSummaryRow>>((ref) {
      final p = ref.watch(reportPeriodProvider);
      return ref.watch(reportsDaoProvider).movementSummary(p.from, p.to);
    });

final locationValuationsProvider =
    FutureProvider.autoDispose<List<LocationValuationRow>>((ref) {
      return ref.watch(reportsDaoProvider).locationValuations();
    });

// ─── Returns (Tab 6) ─────────────────────────────────────────────────────────

final returnsSummaryProvider = FutureProvider.autoDispose<ReturnsSummary>((
  ref,
) {
  final p = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).returnsSummary(p.from, p.to);
});

final returnsByReasonProvider =
    FutureProvider.autoDispose<List<ReasonCountRow>>((ref) {
      final p = ref.watch(reportPeriodProvider);
      return ref.watch(reportsDaoProvider).returnsByReason(p.from, p.to);
    });

final returnsListProvider = FutureProvider.autoDispose<List<Return>>((ref) {
  final p = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).returnsList(p.from, p.to);
});

// ─── Waste & damage (Tab 7) ──────────────────────────────────────────────────

final wasteDamageSummaryProvider =
    FutureProvider.autoDispose<WasteDamageSummary>((ref) {
      final p = ref.watch(reportPeriodProvider);
      return ref.watch(reportsDaoProvider).wasteDamageSummary(p.from, p.to);
    });

final damageByReasonProvider = FutureProvider.autoDispose<List<ReasonCountRow>>(
  (ref) {
    final p = ref.watch(reportPeriodProvider);
    return ref.watch(reportsDaoProvider).damageByReason(p.from, p.to);
  },
);

final wasteDamageDetailProvider =
    FutureProvider.autoDispose<List<WasteDamageDetailRow>>((ref) {
      final p = ref.watch(reportPeriodProvider);
      return ref.watch(reportsDaoProvider).wasteDamageDetail(p.from, p.to);
    });

// ─── Cashier (Tab 8) ─────────────────────────────────────────────────────────

final cashierPerfProvider = FutureProvider.autoDispose<List<CashierPerfRow>>((
  ref,
) {
  final p = ref.watch(reportPeriodProvider);
  return ref.watch(reportsDaoProvider).cashierPerformance(p.from, p.to);
});

// ─── Comparison (Tab 9): current vs previous-equivalent ──────────────────────

final profitPrevProvider = FutureProvider.autoDispose<ProfitReport>((ref) {
  final prev = ref.watch(reportPeriodProvider).previousEquivalent;
  return ref.watch(reportsDaoProvider).profitLoss(prev.from, prev.to);
});

final returnsSummaryPrevProvider = FutureProvider.autoDispose<ReturnsSummary>((
  ref,
) {
  final prev = ref.watch(reportPeriodProvider).previousEquivalent;
  return ref.watch(reportsDaoProvider).returnsSummary(prev.from, prev.to);
});
