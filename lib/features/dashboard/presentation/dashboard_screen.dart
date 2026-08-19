import 'package:intl/intl.dart' hide TextDirection;
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/core/widgets/velocity_stat_card.dart';
import 'package:pos_supermarket/core/widgets/velocity_top_bar.dart';
import 'package:pos_supermarket/core/widgets/velocity_data_table.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'dashboard_provider.dart';

// `.watch()` makes Drift re-emit on every write to the underlying table —
// including cascade deletes — so the dashboard reflects shift / invoice
// changes without any manual invalidation.
final _recentInvoicesProvider = StreamProvider.autoDispose<List<Invoice>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.invoices)
        ..orderBy([
          (i) => OrderingTerm(expression: i.createdAt, mode: OrderingMode.desc),
        ])
        ..limit(10))
      .watch();
});

final _openShiftProvider = StreamProvider.autoDispose<Shift?>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.shifts)
        ..where((s) => s.status.equals('open'))
        ..limit(1))
      .watchSingleOrNull();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final recentAsync = ref.watch(_recentInvoicesProvider);
    final shiftAsync = ref.watch(_openShiftProvider);

    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(child: Text(state.error!))
          : _buildContent(
              context,
              ref,
              state.metrics!,
              recentAsync,
              shiftAsync,
            ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    DashboardMetrics m,
    AsyncValue<List<Invoice>> recentAsync,
    AsyncValue<Shift?> shiftAsync,
  ) {
    final formatter = NumberFormat('#,##0', 'ar');
    return ListView(
      padding: const EdgeInsets.all(0),
      children: [
        const VelocityTopBar(title: 'الرئيسية'),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 0),
              Row(
                children: [
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.calendar_month,
                      iconBgColor: VelocityColors.surfaceContainerHigh,
                      label: 'مبيعات اليوم',
                      value: MoneyUtils.format(m.todaySales),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.description,
                      iconBgColor: VelocityColors.secondaryContainer,
                      valueColor: VelocityColors.secondary,
                      label: 'فواتير اليوم',
                      value: formatter.format(m.todayInvoices),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.warning_amber_rounded,
                      iconBgColor: VelocityColors.errorContainer,
                      valueColor: VelocityColors.error,
                      label: 'منخفض المخزون',
                      value: formatter.format(m.lowStockCount),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.event_busy,
                      iconBgColor: VelocityColors.surfaceContainer,
                      label: 'منتهية قريباً',
                      value: formatter.format(m.expiringSoon.length),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: _SalesChart(m: m)),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: Column(
                      children: [
                        _ShiftCard(shiftAsync: shiftAsync),
                        const SizedBox(height: 12),
                        _ActionGrid(),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _AlertsRow(m: m),
              const SizedBox(height: 24),
              _RecentTransactions(recentAsync: recentAsync),
            ],
          ),
        ),
      ],
    );
  }
}

class _SalesChart extends StatefulWidget {
  final DashboardMetrics m;
  const _SalesChart({required this.m});

  @override
  State<_SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<_SalesChart> {
  bool _monthly = false;

  List<DailySalesPoint> get _data =>
      _monthly ? widget.m.salesMonth : widget.m.salesWeek;

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _monthly ? 'مبيعات آخر 6 أشهر' : 'مبيعات آخر 7 أيام',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              _ToggleChip(
                label: 'أسبوعي',
                isActive: !_monthly,
                onTap: () => setState(() => _monthly = false),
              ),
              const SizedBox(width: 8),
              _ToggleChip(
                label: 'شهري',
                isActive: _monthly,
                onTap: () => setState(() => _monthly = true),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: (data.isEmpty || data.every((s) => s.amount == 0))
                ? Center(
                    child: Text(
                      'لا توجد بيانات',
                      style: TextStyle(
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY:
                          data
                                  .map((s) => s.amount.toDouble())
                                  .reduce((a, b) => a > b ? a : b) *
                              1.2 +
                          1000,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final i = group.x;
                            if (i < 0 || i >= data.length) return null;
                            return BarTooltipItem(
                              '${data[i].label}\n${MoneyUtils.format(data[i].amount)}',
                              const TextStyle(
                                color: VelocityColors.onPrimary,
                                fontSize: 12,
                                fontFamily: 'NotoSansArabic',
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 0 || i >= data.length)
                                return const SizedBox();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  data[i].label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: VelocityColors.onSurfaceVariant,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      barGroups: data
                          .asMap()
                          .entries
                          .map(
                            (e) => BarChartGroupData(
                              x: e.key,
                              barRods: [
                                BarChartRodData(
                                  toY: e.value.amount.toDouble(),
                                  color: VelocityColors.primaryContainer,
                                  width: _monthly ? 26 : 28,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback? onTap;
  const _ToggleChip({required this.label, required this.isActive, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? VelocityColors.secondaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isActive
                ? VelocityColors.secondaryContainer
                : VelocityColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isActive
                ? VelocityColors.onSecondaryContainer
                : VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

class _ShiftCard extends ConsumerWidget {
  final AsyncValue<Shift?> shiftAsync;
  const _ShiftCard({required this.shiftAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: VelocityColors.primaryContainer,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: VelocityColors.secondary.withAlpha(30),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'وردية مفتوحة',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.secondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.chevron_left,
                color: VelocityColors.onPrimary,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),
          shiftAsync.when(
            data: (shift) {
              if (shift == null) {
                return const Text(
                  'لا توجد وردية مفتوحة',
                  style: TextStyle(
                    color: VelocityColors.onPrimaryContainer,
                    fontFamily: 'NotoSansArabic',
                  ),
                );
              }
              final d = shift.openedAt;
              final timeStr =
                  '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'وردية رقم ${shift.shiftNumber ?? shift.id}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: VelocityColors.onPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الافتتاح: $timeStr',
                    style: const TextStyle(
                      fontSize: 13,
                      color: VelocityColors.onPrimaryContainer,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  if (shift.cashierName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'الكاشير: ${shift.cashierName}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: VelocityColors.onPrimaryContainer,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    'رأس المال: ${MoneyUtils.format(shift.openingFloat)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: VelocityColors.onPrimaryContainer,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            // This card sits on the dark primaryContainer background, so it
            // needs the light-on-dark error red, not the light-surface one.
            error: (_, __) => const Text(
              'خطأ في التحميل',
              style: TextStyle(
                color: VelocityColors.errorOnDark,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _QuickActionCard(
          icon: Icons.move_to_inbox_outlined,
          label: 'استلام بضاعة',
          onTap: () => context.go('/inventory?tab=receiving'),
        ),
        const SizedBox(height: 8),
        _QuickActionCard(
          icon: Icons.swap_horiz,
          label: 'نقل للماركت',
          onTap: () => context.go('/inventory?tab=transfer'),
        ),
        const SizedBox(height: 8),
        _QuickActionCard(
          icon: Icons.fact_check_outlined,
          label: 'جرد المخزون',
          onTap: () => context.go('/inventory?tab=stocktake'),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          border: Border.all(color: VelocityColors.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: VelocityColors.secondaryContainer,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Icon(
                icon,
                color: VelocityColors.onSecondaryContainer,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
            Icon(
              Icons.chevron_left,
              color: VelocityColors.onSurfaceVariant,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Alerts row (expiry + low stock) ─────────────────────────────────────────

class _AlertsRow extends ConsumerWidget {
  final DashboardMetrics m;
  const _AlertsRow({required this.m});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = TimeUtils.egyptNow();
    final expiringTop3 = m.expiringSoon.take(3).toList();
    final hasUrgent = expiringTop3.any((p) {
      final exp = p.expiryDate;
      if (exp == null) return false;
      return exp.difference(now).inDays <= 7;
    });

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _AlertCard(
            icon: Icons.event_busy,
            title: 'تنبيهات الصلاحية',
            countLabel: '${m.expiringSoon.length} منتج قارب الانتهاء',
            accent: hasUrgent ? VelocityColors.error : VelocityColors.secondary,
            borderAccent: hasUrgent ? VelocityColors.error : null,
            items: expiringTop3.map((p) {
              final exp = p.expiryDate;
              final daysLeft = exp == null ? 0 : exp.difference(now).inDays;
              final trailing = daysLeft < 0 ? 'منتهي' : '$daysLeft يوم';
              return _AlertItem(primary: p.nameAr, trailing: trailing);
            }).toList(),
            onSeeAll: () => context.go('/inventory?tab=expiry'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _AlertCard(
            icon: Icons.warning_amber_rounded,
            title: 'تنبيهات المخزون المنخفض',
            countLabel: '${m.lowStockCount} منتج منخفض المخزون',
            accent: m.lowStockCount > 0
                ? const Color(0xFFD97706)
                : VelocityColors.secondary,
            borderAccent: m.lowStockCount > 0 ? const Color(0xFFD97706) : null,
            // List omitted — dashboard provider exposes count only, not the
            // products list. Link below opens the inventory board where the
            // owner can filter to "منخفض".
            items: const [],
            onSeeAll: () => context.go('/inventory?tab=board'),
          ),
        ),
      ],
    );
  }
}

class _AlertItem {
  final String primary;
  final String trailing;
  const _AlertItem({required this.primary, required this.trailing});
}

class _AlertCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String countLabel;
  final Color accent;
  final Color? borderAccent;
  final List<_AlertItem> items;
  final VoidCallback onSeeAll;
  const _AlertCard({
    required this.icon,
    required this.title,
    required this.countLabel,
    required this.accent,
    required this.borderAccent,
    required this.items,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(
          color: borderAccent ?? VelocityColors.outlineVariant,
          width: borderAccent != null ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.onSurface,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            countLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: accent,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...items.map(
              (it) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 5,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        it.primary,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ),
                    Text(
                      it.trailing,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onSeeAll,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_left, size: 16, color: accent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTransactions extends ConsumerWidget {
  final AsyncValue<List<Invoice>> recentAsync;
  const _RecentTransactions({required this.recentAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return recentAsync.when(
      data: (invoices) {
        if (invoices.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: VelocityColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(
                VelocityDims.borderRadiusFull,
              ),
              border: Border.all(color: VelocityColors.outlineVariant),
            ),
            child: Center(
              child: Text(
                'لا توجد معاملات حديثة',
                style: TextStyle(
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ),
          );
        }
        return VelocityDataTable(
          header: Row(
            children: [
              Text(
                'آخر المعاملات',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => context.go('/reports'),
                child: Text(
                  'عرض الكل',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.secondary,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
          columns: const [
            DataColumn(label: Text('رقم الفاتورة')),
            DataColumn(label: Text('الوقت')),
            DataColumn(label: Text('المبلغ')),
            DataColumn(label: Text('الحالة')),
          ],
          rows: invoices.map((inv) {
            final d = inv.createdAt;
            final timeStr =
                '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    '#${inv.id}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(
                  Text(
                    timeStr,
                    style: TextStyle(color: VelocityColors.onSurfaceVariant),
                  ),
                ),
                DataCell(
                  Text(
                    MoneyUtils.format(inv.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontFamily: 'IBM Plex Mono',
                    ),
                  ),
                ),
                DataCell(_StatusBadge(label: 'مكتمل', isComplete: true)),
              ],
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(child: Text('خطأ في التحميل')),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final bool isComplete;
  const _StatusBadge({required this.label, required this.isComplete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isComplete
            ? VelocityColors.secondaryContainer
            : VelocityColors.surfaceContainer,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isComplete
              ? VelocityColors.onSecondaryContainer
              : VelocityColors.onSurfaceVariant,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }
}
