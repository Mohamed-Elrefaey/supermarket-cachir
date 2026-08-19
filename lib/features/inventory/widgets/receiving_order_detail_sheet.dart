import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/inventory/tabs/receiving_orders_tab.dart';

class ReceivingOrderDetailSheet extends ConsumerWidget {
  final GoodsReceipt receipt;
  final String supplierName;

  const ReceivingOrderDetailSheet({
    super.key,
    required this.receipt,
    required this.supplierName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(goodsReceiptItemsProvider(receipt.id));
    final productsAsync = ref.watch(_allProductsProvider);
    final d = receipt.createdAt;
    final dateStr =
        '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (_, controller) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  'تفاصيل إذن #GR-${receipt.id.toString().padLeft(4, '0')}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'المورد: $supplierName',
                style: TextStyle(
                  fontSize: 13,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ),
            const Divider(height: 18),
            Expanded(
              child: itemsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('خطأ: $e')),
                data: (items) => productsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('خطأ: $e')),
                  data: (products) {
                    final byId = {for (final p in products) p.id: p};
                    return ListView(
                      controller: controller,
                      padding: EdgeInsets.zero,
                      children: [
                        Card(
                          margin: EdgeInsets.zero,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              VelocityColors.surfaceContainerLow,
                            ),
                            columns: const [
                              DataColumn(label: Text('المنتج')),
                              DataColumn(label: Text('النوع')),
                              DataColumn(label: Text('الكمية')),
                              DataColumn(label: Text('سعر التكلفة')),
                              DataColumn(label: Text('الإجمالي')),
                            ],
                            rows: items.map((it) {
                              final p = byId[it.productId];
                              final isWeight = p?.type == 'weight';
                              final isCarton =
                                  !isWeight &&
                                  hasCartonConcept(p?.piecesPerCarton);
                              final qtyStr = isWeight
                                  ? '${(it.qtyGrams / 1000).toStringAsFixed(3)} كجم'
                                  : isCarton
                                  ? '${CartonBreakdown(totalPieces: it.qtyUnits, piecesPerCarton: p!.piecesPerCarton!).formatted} = ${it.qtyUnits} قطعة'
                                  : '${it.qtyUnits} قطعة';
                              final lineTotal = isWeight
                                  ? (it.qtyGrams * it.unitCost) ~/ 1000
                                  : it.qtyUnits * it.unitCost;
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      p?.nameAr ?? '#${it.productId}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(isWeight ? 'وزن' : 'قطعة')),
                                  DataCell(Text(qtyStr)),
                                  DataCell(
                                    Text(MoneyUtils.format(it.unitCost)),
                                  ),
                                  DataCell(
                                    Text(
                                      MoneyUtils.format(lineTotal),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: VelocityColors.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجمالي تكلفة الإذن',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    MoneyUtils.format(receipt.totalCost),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: VelocityColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Local cached products provider — single query per sheet open.
final _allProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.products,
  )..orderBy([(p) => drift.OrderingTerm(expression: p.nameAr)])).get();
});
