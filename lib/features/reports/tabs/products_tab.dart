import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_section.dart';

class ProductsTab extends ConsumerWidget {
  const ProductsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productSalesProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (rows) {
        if (rows.isEmpty) {
          return const ReportEmpty(message: 'لا توجد مبيعات في هذه الفترة');
        }
        final top = rows.take(10).toList();
        // Slow moving = lowest numeric quantity sold.
        final slow =
            ([...rows]..sort((a, b) => a.numericQty.compareTo(b.numericQty)))
                .take(10)
                .toList();

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ReportPanel(
              title: '🏆 الأكثر مبيعاً (أعلى 10)',
              child: _table(top, ranked: true),
            ),
            const SizedBox(height: 24),
            ReportPanel(
              title: '🐌 الأبطأ حركة (أقل 10)',
              child: _table(slow, ranked: false),
            ),
          ],
        );
      },
    );
  }

  Widget _table(List<ProductSalesRow> rows, {required bool ranked}) {
    return ReportTableView(
      columns: const [
        DataColumn(label: Text('#')),
        DataColumn(label: Text('المنتج')),
        DataColumn(label: Text('الكمية المباعة')),
        DataColumn(label: Text('الإيرادات')),
        DataColumn(label: Text('% من الإجمالي')),
      ],
      rows: [
        for (var i = 0; i < rows.length; i++)
          DataRow(
            cells: [
              DataCell(Text('${i + 1}')),
              DataCell(
                Text(
                  rows[i].name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              DataCell(Text(rows[i].qtyLabel)),
              DataCell(
                Text(
                  MoneyUtils.format(rows[i].revenue),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.secondary,
                  ),
                ),
              ),
              DataCell(Text('${rows[i].sharePct.toStringAsFixed(1)}%')),
            ],
          ),
      ],
    );
  }
}
