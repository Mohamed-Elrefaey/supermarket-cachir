import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/widgets/admin_table.dart';

import 'transfer_notifier.dart';

class TransferListScreen extends ConsumerWidget {
  const TransferListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transferProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('تحويل مخزون')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.transfers.isEmpty
          ? const AdminEmpty(message: 'لا توجد تحويلات')
          : SingleChildScrollView(
              child: AdminDataTable(
                columns: const [
                  DataColumn(label: Text('رقم التحويل')),
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('ملاحظات')),
                  DataColumn(label: Text('')),
                ],
                rows: state.transfers.map((t) {
                  final d = t.createdAt;
                  final date =
                      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                  return DataRow(
                    onSelectChanged: (_) => context.push('/transfers/${t.id}'),
                    cells: [
                      DataCell(
                        Text(
                          '#${t.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(date)),
                      DataCell(
                        Text(
                          t.notes ?? '—',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      DataCell(
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: () => context.push('/transfers/${t.id}'),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await context.push('/transfers/add');
          ref.invalidate(transferProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
