import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/widgets/report_section.dart';
import 'package:pos_supermarket/features/reports/widgets/report_summary_card.dart';

const _movementTypeLabels = <String, String>{
  'receiving': 'استلام بضاعة',
  'transferIn': 'تحويل وارد',
  'transferOut': 'تحويل صادر',
  'sale': 'مبيعات',
  'returnSale': 'مرتجعات',
  'waste': 'هالك',
  'damage': 'تالف',
  'stocktakeAdjust': 'تسوية جرد',
};

class InventoryReportTab extends ConsumerWidget {
  const InventoryReportTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(inventorySummaryProvider);
    final movementsAsync = ref.watch(movementSummaryProvider);
    final locationsAsync = ref.watch(locationValuationsProvider);

    return summaryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (s) {
        final movements = movementsAsync.maybeWhen(
          data: (m) => m,
          orElse: () => const <MovementSummaryRow>[],
        );
        final locations = locationsAsync.maybeWhen(
          data: (l) => l,
          orElse: () => const <LocationValuationRow>[],
        );

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            reportCardsRow([
              ReportSummaryCard(
                icon: Icons.inventory_2_outlined,
                label: 'إجمالي الأصناف',
                value: '${s.productCount}',
              ),
              ReportSummaryCard(
                icon: Icons.account_balance_wallet_outlined,
                label: 'قيمة المخزون (تكلفة)',
                value: MoneyUtils.format(s.stockValue),
              ),
              ReportSummaryCard(
                icon: Icons.warning_amber_rounded,
                label: 'منتجات منخفضة',
                value: '${s.lowStockCount}',
                iconColor: const Color(0xFFD97706),
              ),
              ReportSummaryCard(
                icon: Icons.remove_shopping_cart_outlined,
                label: 'منتجات نافدة',
                value: '${s.outOfStockCount}',
                iconColor: VelocityColors.error,
              ),
            ]),
            const SizedBox(height: 24),
            ReportPanel(
              title: 'ملخص حركة المخزون',
              child: ReportTableView(
                columns: const [
                  DataColumn(label: Text('نوع الحركة')),
                  DataColumn(label: Text('عدد العمليات')),
                  DataColumn(label: Text('إجمالي الكمية')),
                  DataColumn(label: Text('إجمالي القيمة')),
                ],
                rows: [
                  for (final m in movements)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            _movementTypeLabels[m.type] ?? m.type,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text('${m.count}')),
                        DataCell(Text('${m.qty}')),
                        DataCell(Text(MoneyUtils.format(m.value))),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ReportPanel(
              title: 'تقييم المخزون حسب الموقع',
              child: ReportTableView(
                columns: const [
                  DataColumn(label: Text('الموقع')),
                  DataColumn(label: Text('عدد المنتجات')),
                  DataColumn(label: Text('إجمالي القطع')),
                  DataColumn(label: Text('قيمة المخزون')),
                ],
                rows: [
                  for (final l in locations)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            l.location == AppConstants.supermarketLocation
                                ? 'السوبر ماركت'
                                : 'المخزن',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text('${l.productCount}')),
                        DataCell(Text('${l.totalUnits}')),
                        DataCell(
                          Text(
                            MoneyUtils.format(l.value),
                            style: const TextStyle(fontWeight: FontWeight.w700),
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
