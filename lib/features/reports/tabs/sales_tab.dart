import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/model/report_period.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_summary_card.dart';

class SalesTab extends ConsumerWidget {
  const SalesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daysAsync = ref.watch(salesByDayProvider);
    final totalsAsync = ref.watch(salesTotalsProvider);
    final prevAsync = ref.watch(salesTotalsPrevProvider);
    final hourlyAsync = ref.watch(salesByHourProvider);

    return daysAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (days) {
        final totals = totalsAsync.maybeWhen(
          data: (t) => t,
          orElse: () => const SalesTotals(),
        );
        final prev = prevAsync.maybeWhen(
          data: (t) => t,
          orElse: () => const SalesTotals(),
        );

        if (days.isEmpty) {
          return const _Empty(message: 'لا توجد مبيعات في هذه الفترة');
        }

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _summaryRow(totals, prev),
            const SizedBox(height: 24),
            _SalesChart(days: days),
            const SizedBox(height: 24),
            hourlyAsync.maybeWhen(
              data: (h) => _HourlyHeatmap(hours: h),
              orElse: () => const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),
            _BreakdownTable(days: days, totals: totals),
          ],
        );
      },
    );
  }

  Widget _summaryRow(SalesTotals t, SalesTotals prev) {
    // IntrinsicHeight gives the Row a bounded height (the tallest card) so the
    // stretched Expanded cards size correctly inside the unbounded ListView.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ReportSummaryCard(
              icon: Icons.payments_outlined,
              label: 'إجمالي المبيعات',
              value: MoneyUtils.format(t.total),
              changePercent: percentChange(t.total, prev.total),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ReportSummaryCard(
              icon: Icons.receipt_long_outlined,
              label: 'عدد الفواتير',
              value: '${t.invoiceCount}',
              changePercent: percentChange(t.invoiceCount, prev.invoiceCount),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ReportSummaryCard(
              icon: Icons.calculate_outlined,
              label: 'متوسط قيمة الفاتورة',
              value: MoneyUtils.format(t.avgInvoice),
              changePercent: percentChange(t.avgInvoice, prev.avgInvoice),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chart ───────────────────────────────────────────────────────────────────

class _SalesChart extends StatefulWidget {
  final List<DailySalesRow> days;
  const _SalesChart({required this.days});

  @override
  State<_SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<_SalesChart> {
  int _type = 0; // 0 bar, 1 line

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'حركة المبيعات',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Toggle(
            label: 'أعمدة',
            active: _type == 0,
            onTap: () => setState(() => _type = 0),
          ),
          const SizedBox(width: 8),
          _Toggle(
            label: 'خطي',
            active: _type == 1,
            onTap: () => setState(() => _type = 1),
          ),
        ],
      ),
      child: SizedBox(
        height: 240,
        child: _type == 0 ? _buildBar() : _buildLine(),
      ),
    );
  }

  double get _maxY {
    final m = widget.days
        .map((d) => d.total)
        .fold<int>(0, (a, b) => a > b ? a : b);
    return m == 0 ? 1000 : m * 1.25;
  }

  Widget _bottomTitle(double v) {
    final i = v.toInt();
    if (i < 0 || i >= widget.days.length) return const SizedBox.shrink();
    // Show at most ~10 labels to avoid crowding.
    final step = (widget.days.length / 10).ceil();
    if (i % step != 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        DateFormat('d/M').format(widget.days[i].date),
        style: TextStyle(fontSize: 10, color: VelocityColors.onSurfaceVariant),
      ),
    );
  }

  FlTitlesData get _titles => FlTitlesData(
    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        getTitlesWidget: (v, _) => _bottomTitle(v),
      ),
    ),
  );

  Widget _buildBar() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _maxY,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: _titles,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, gi, rod, ri) {
              final d = widget.days[group.x];
              return BarTooltipItem(
                '${DateFormat('d/M').format(d.date)}\n${MoneyUtils.format(d.total)}',
                const TextStyle(
                  color: VelocityColors.onPrimary,
                  fontSize: 11,
                  fontFamily: 'NotoSansArabic',
                ),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < widget.days.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: widget.days[i].total.toDouble(),
                  width: widget.days.length > 20 ? 8 : 18,
                  color: VelocityColors.secondary,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLine() {
    return LineChart(
      LineChartData(
        maxY: _maxY,
        minY: 0,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: _titles,
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots.map((s) {
              final d = widget.days[s.x.toInt()];
              return LineTooltipItem(
                '${DateFormat('d/M').format(d.date)}\n${MoneyUtils.format(d.total)}',
                const TextStyle(
                  color: VelocityColors.onPrimary,
                  fontSize: 11,
                  fontFamily: 'NotoSansArabic',
                ),
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < widget.days.length; i++)
                FlSpot(i.toDouble(), widget.days[i].total.toDouble()),
            ],
            isCurved: true,
            color: VelocityColors.secondary,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: VelocityColors.secondary.withAlpha(30),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hourly heatmap ──────────────────────────────────────────────────────────

class _HourlyHeatmap extends StatelessWidget {
  final List<HourlySalesRow> hours;
  const _HourlyHeatmap({required this.hours});

  @override
  Widget build(BuildContext context) {
    // Only show trading hours 8..23.
    final shown = hours.where((h) => h.hour >= 8 && h.hour <= 23).toList();
    final max = shown.fold<int>(0, (a, b) => a > b.total ? a : b.total);
    final peak = shown.isEmpty
        ? null
        : shown.reduce((a, b) => a.total >= b.total ? a : b);

    return _Panel(
      title: 'المبيعات حسب الساعة (أوقات الذروة)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final h in shown)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 60,
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: max == 0
                              ? 0.02
                              : (h.total / max).clamp(0.02, 1),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: VelocityColors.secondary.withAlpha(
                                max == 0
                                    ? 40
                                    : (60 + (h.total / max * 195)).round(),
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${h.hour}',
                        style: TextStyle(
                          fontSize: 9,
                          color: VelocityColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (peak != null && peak.total > 0) ...[
            const SizedBox(height: 10),
            Text(
              'الذروة: الساعة ${peak.hour}:00 (${MoneyUtils.format(peak.total)})',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: VelocityColors.secondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Breakdown table ─────────────────────────────────────────────────────────

class _BreakdownTable extends StatelessWidget {
  final List<DailySalesRow> days;
  final SalesTotals totals;
  const _BreakdownTable({required this.days, required this.totals});

  @override
  Widget build(BuildContext context) {
    final reversed = days.reversed.toList();
    return _Panel(
      title: 'تفصيل المبيعات اليومية',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            VelocityColors.surfaceContainerLow,
          ),
          columns: const [
            DataColumn(label: Text('التاريخ')),
            DataColumn(label: Text('عدد الفواتير')),
            DataColumn(label: Text('نقدي')),
            DataColumn(label: Text('الإجمالي')),
          ],
          rows: [
            for (final d in reversed)
              DataRow(
                cells: [
                  DataCell(Text(DateFormat('yyyy/MM/dd').format(d.date))),
                  DataCell(Text('${d.invoiceCount}')),
                  DataCell(Text(MoneyUtils.format(d.cash))),
                  DataCell(
                    Text(
                      MoneyUtils.format(d.total),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            DataRow(
              color: WidgetStateProperty.all(
                VelocityColors.secondaryContainer.withAlpha(60),
              ),
              cells: [
                const DataCell(
                  Text(
                    'الإجمالي',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                DataCell(
                  Text(
                    '${totals.invoiceCount}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                DataCell(
                  Text(
                    MoneyUtils.format(totals.cash),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                DataCell(
                  Text(
                    MoneyUtils.format(totals.total),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared little widgets ───────────────────────────────────────────────────

class _Panel extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const _Panel({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Toggle({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? VelocityColors.secondaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: active
                ? VelocityColors.secondaryContainer
                : VelocityColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active
                ? VelocityColors.onSecondaryContainer
                : VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String message;
  const _Empty({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bar_chart,
            size: 56,
            color: VelocityColors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}
