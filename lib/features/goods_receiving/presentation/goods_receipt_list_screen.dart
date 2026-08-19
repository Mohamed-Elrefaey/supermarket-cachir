import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/admin_table.dart';

import 'goods_receipt_notifier.dart';

class GoodsReceiptListScreen extends ConsumerWidget {
  const GoodsReceiptListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(goodsReceiptProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('إذن استلام بضاعة')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.receipts.isEmpty
          ? const AdminEmpty(message: 'لا توجد إذون استلام')
          : SingleChildScrollView(
              child: AdminDataTable(
                columns: const [
                  DataColumn(label: Text('رقم الإذن')),
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('المرجع')),
                  DataColumn(label: Text('التكلفة الإجمالية')),
                  DataColumn(label: Text('من الدرج')),
                  DataColumn(label: Text('')),
                ],
                rows: state.receipts.map((r) {
                  final d = r.createdAt;
                  final date =
                      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                  return DataRow(
                    onSelectChanged: (_) =>
                        context.push('/goods-receiving/${r.id}'),
                    cells: [
                      DataCell(
                        Text(
                          '#${r.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(date)),
                      DataCell(Text(r.reference ?? '—')),
                      DataCell(Text(MoneyUtils.format(r.totalCost))),
                      DataCell(
                        Icon(
                          r.fromDrawer
                              ? Icons.check_circle
                              : Icons.remove_circle_outline,
                          size: 16,
                          color: r.fromDrawer ? Colors.green : Colors.grey,
                        ),
                      ),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: () =>
                              context.push('/goods-receiving/${r.id}'),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await context.push('/goods-receiving/add');
          ref.invalidate(goodsReceiptProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
