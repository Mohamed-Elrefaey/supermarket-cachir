import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_section.dart';
import 'package:pos_supermarket/features/reports/widgets/report_summary_card.dart';

const _pieColors = [
  Color(0xFF16A34A),
  Color(0xFF2563EB),
  Color(0xFFD97706),
  Color(0xFFDC2626),
  Color(0xFF7C3AED),
  Color(0xFF0891B2),
];

class ReturnsReportTab extends ConsumerWidget {
  const ReturnsReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(returnsSummaryProvider);
    final byReasonAsync = ref.watch(returnsByReasonProvider);
    final listAsync = ref.watch(returnsListProvider);

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (s) {
        if (s.count == 0) {
          return const ReportEmpty(
            message: 'لا توجد مرتجعات في هذه الفترة',
            icon: Icons.assignment_return_outlined,
          );
        }
        final reasons = byReasonAsync.maybeWhen(
          data: (r) => r,
          orElse: () => const <ReasonCountRow>[],
        );
        final list = listAsync.maybeWhen(
          data: (l) => l,
          orElse: () => const <Return>[],
        );

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            reportCardsRow([
              ReportSummaryCard(
                icon: Icons.assignment_return_outlined,
                label: 'عدد المرتجعات',
                value: '${s.count}',
              ),
              ReportSummaryCard(
                icon: Icons.money_off,
                label: 'إجمالي القيمة',
                value: MoneyUtils.format(s.totalValue),
                iconColor: VelocityColors.error,
              ),
              ReportSummaryCard(
                icon: Icons.percent,
                label: 'نسبة الإرجاع',
                value: '${s.ratePct.toStringAsFixed(1)}%',
                subtitle: 'من المبيعات',
              ),
              ReportSummaryCard(
                icon: Icons.label_important_outline,
                label: 'أكثر سبب للإرجاع',
                value: s.topReason,
              ),
            ]),
            const SizedBox(height: 24),
            if (reasons.isNotEmpty) _ReasonsPie(reasons: reasons),
            const SizedBox(height: 24),
            ReportPanel(
              title: 'تفاصيل المرتجعات',
              child: ReportTableView(
                columns: const [
                  DataColumn(label: Text('رقم المرتجع')),
                  DataColumn(label: Text('الفاتورة')),
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('القيمة')),
                  DataColumn(label: Text('السبب')),
                ],
                rows: [
                  for (final r in list)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '#R-${r.id.toString().padLeft(5, '0')}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text('#${r.invoiceId}')),
                        DataCell(
                          Text(DateFormat('yyyy/MM/dd').format(r.createdAt)),
                        ),
                        DataCell(
                          Text(
                            MoneyUtils.format(r.totalValuePiastres),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: VelocityColors.error,
                            ),
                          ),
                        ),
                        DataCell(Text(r.reason)),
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

class _ReasonsPie extends StatelessWidget {
  final List<ReasonCountRow> reasons;
  const _ReasonsPie({required this.reasons});

  @override
  Widget build(BuildContext context) {
    final total = reasons.fold<int>(0, (s, r) => s + r.count);
    return ReportPanel(
      title: 'المرتجعات حسب السبب',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 180,
            height: 180,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 36,
                sections: [
                  for (var i = 0; i < reasons.length; i++)
                    PieChartSectionData(
                      value: reasons[i].count.toDouble(),
                      color: _pieColors[i % _pieColors.length],
                      radius: 50,
                      title: total == 0
                          ? ''
                          : '${(reasons[i].count / total * 100).round()}%',
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < reasons.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _pieColors[i % _pieColors.length],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reasons[i].reason,
                            style: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                        ),
                        Text(
                          '${reasons[i].count} (${MoneyUtils.format(reasons[i].value)})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
