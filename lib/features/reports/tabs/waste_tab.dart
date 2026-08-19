import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_section.dart';
import 'package:pos_supermarket/features/reports/widgets/report_summary_card.dart';

class WasteTab extends ConsumerWidget {
  const WasteTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(wasteDamageSummaryProvider);
    final byReasonAsync = ref.watch(damageByReasonProvider);
    final detailAsync = ref.watch(wasteDamageDetailProvider);

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (s) {
        if (s.totalLoss == 0) {
          return const ReportEmpty(
            message: 'لا يوجد هالك أو تالف في هذه الفترة',
            icon: Icons.recycling,
          );
        }
        final reasons = byReasonAsync.maybeWhen(
          data: (r) => r,
          orElse: () => const <ReasonCountRow>[],
        );
        final detail = detailAsync.maybeWhen(
          data: (d) => d,
          orElse: () => const <WasteDamageDetailRow>[],
        );

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            reportCardsRow([
              ReportSummaryCard(
                icon: Icons.water_drop_outlined,
                label: 'الهالك',
                value: MoneyUtils.format(s.wasteValue),
                iconColor: const Color(0xFFD97706),
              ),
              ReportSummaryCard(
                icon: Icons.broken_image_outlined,
                label: 'التالف',
                value: MoneyUtils.format(s.damageValue),
                iconColor: VelocityColors.error,
              ),
              ReportSummaryCard(
                icon: Icons.summarize_outlined,
                label: 'الخسارة الكلية',
                value: MoneyUtils.format(s.totalLoss),
              ),
            ]),
            const SizedBox(height: 24),
            if (reasons.isNotEmpty) _ReasonBars(reasons: reasons),
            const SizedBox(height: 24),
            ReportPanel(
              title: 'تفاصيل الهالك والتالف',
              child: ReportTableView(
                columns: const [
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('المنتج')),
                  DataColumn(label: Text('النوع')),
                  DataColumn(label: Text('الموقع')),
                  DataColumn(label: Text('الكمية')),
                  DataColumn(label: Text('السبب')),
                  DataColumn(label: Text('القيمة')),
                ],
                rows: [
                  for (final d in detail)
                    DataRow(
                      cells: [
                        DataCell(Text(DateFormat('yyyy/MM/dd').format(d.date))),
                        DataCell(
                          Text(
                            d.productName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text(d.kind)),
                        DataCell(
                          Text(
                            d.location == AppConstants.supermarketLocation
                                ? 'الماركت'
                                : 'المخزن',
                          ),
                        ),
                        DataCell(Text(d.qtyLabel)),
                        DataCell(Text(d.reason)),
                        DataCell(
                          Text(
                            MoneyUtils.format(d.value),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: VelocityColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReasonBars extends StatelessWidget {
  final List<ReasonCountRow> reasons;
  const _ReasonBars({required this.reasons});

  @override
  Widget build(BuildContext context) {
    final max = reasons.fold<int>(0, (a, b) => a > b.value ? a : b.value);
    return ReportPanel(
      title: 'التالف حسب السبب',
      child: SizedBox(
        height: 200,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: max == 0 ? 100 : max * 1.25,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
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
                    if (i < 0 || i >= reasons.length) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        reasons[i].reason,
                        style: TextStyle(
                          fontSize: 10,
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < reasons.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: reasons[i].value.toDouble(),
                      width: 28,
                      color: VelocityColors.error,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
