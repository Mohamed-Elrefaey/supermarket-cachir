import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_section.dart';
import 'package:pos_supermarket/features/reports/widgets/report_summary_card.dart';

class ProfitTab extends ConsumerWidget {
  const ProfitTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plAsync = ref.watch(profitLossProvider);
    final productsAsync = ref.watch(productProfitsProvider);

    return plAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (pl) {
        if (pl.revenue == 0) {
          return const ReportEmpty(message: 'لا توجد بيانات في هذه الفترة');
        }
        final products = productsAsync.maybeWhen(
          data: (p) => p,
          orElse: () => const <ProductProfitRow>[],
        );
        final mostProfitable = products.take(10).toList();
        final leastProfitable = (products.reversed.take(10).toList());

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            reportCardsRow([
              ReportSummaryCard(
                icon: Icons.trending_up,
                label: 'إجمالي الإيرادات',
                value: MoneyUtils.format(pl.revenue),
              ),
              ReportSummaryCard(
                icon: Icons.shopping_cart_outlined,
                label: 'تكلفة البضاعة',
                value: MoneyUtils.format(pl.cogs),
                iconColor: VelocityColors.error,
              ),
              ReportSummaryCard(
                icon: Icons.savings_outlined,
                label: 'صافي الربح',
                value: MoneyUtils.format(pl.netProfit),
                iconColor: VelocityColors.secondary,
              ),
              ReportSummaryCard(
                icon: Icons.percent,
                label: 'هامش الربح',
                value: '${pl.grossMargin.toStringAsFixed(1)}%',
              ),
            ]),
            const SizedBox(height: 24),
            _PLStatement(pl: pl),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ProfitTable(
                    title: 'الأكثر ربحية',
                    rows: mostProfitable,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ProfitTable(
                    title: 'الأقل ربحية',
                    rows: leastProfitable,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _PLStatement extends StatelessWidget {
  final ProfitReport pl;
  const _PLStatement({required this.pl});

  @override
  Widget build(BuildContext context) {
    return ReportPanel(
      title: 'تحليل الربح والخسارة',
      child: Column(
        children: [
          _line('(+) إجمالي المبيعات', pl.revenue),
          _line('(-) تكلفة البضاعة المباعة', pl.cogs, neg: true),
          const Divider(),
          _line('(=) إجمالي الربح', pl.grossProfit, bold: true),
          const SizedBox(height: 6),
          _line('(-) قيمة الهالك', pl.wasteValue, neg: true),
          _line('(-) قيمة التالف', pl.damageValue, neg: true),
          _line('(-) قيمة المرتجعات', pl.returnsValue, neg: true),
          const Divider(),
          _line('(=) صافي الربح', pl.netProfit, bold: true),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'هامش الربح الإجمالي: ${pl.grossMargin.toStringAsFixed(1)}%   •   '
              'هامش الربح الصافي: ${pl.netMargin.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: VelocityColors.onSurfaceVariant,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(String label, int value, {bool neg = false, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            '${MoneyUtils.format(value)}',
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: neg ? VelocityColors.error : VelocityColors.onSurface,
              fontFamily: 'IBM Plex Mono',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitTable extends StatelessWidget {
  final String title;
  final List<ProductProfitRow> rows;
  const _ProfitTable({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return ReportPanel(
      title: title,
      child: ReportTableView(
        columns: const [
          DataColumn(label: Text('المنتج')),
          DataColumn(label: Text('الكمية')),
          DataColumn(label: Text('الربح')),
          DataColumn(label: Text('الهامش')),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              cells: [
                DataCell(
                  Text(
                    r.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(Text(r.qtyLabel)),
                DataCell(
                  Text(
                    MoneyUtils.format(r.profit),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: r.profit >= 0
                          ? VelocityColors.secondary
                          : VelocityColors.error,
                    ),
                  ),
                ),
                DataCell(Text('${r.margin.toStringAsFixed(1)}%')),
              ],
            ),
        ],
      ),
    );
  }
}
