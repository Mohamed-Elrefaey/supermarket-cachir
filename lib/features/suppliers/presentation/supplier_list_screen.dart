import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/widgets/admin_table.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class SupplierListScreen extends ConsumerWidget {
  const SupplierListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suppliers = ref.watch(_suppliersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الموردين')),
      body: suppliers.when(
        data: (list) => list.isEmpty
            ? const AdminEmpty(message: 'لا يوجد موردين')
            : SingleChildScrollView(
                child: AdminDataTable(
                  columns: const [
                    DataColumn(label: Text('الاسم')),
                    DataColumn(label: Text('الهاتف')),
                    DataColumn(label: Text('العنوان')),
                    DataColumn(label: Text('ملاحظات')),
                  ],
                  rows: list
                      .map(
                        (s) => DataRow(
                          cells: [
                            DataCell(
                              Text(
                                s.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            DataCell(Text(s.phone ?? '—')),
                            DataCell(
                              Text(
                                s.address ?? '—',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                            DataCell(
                              Text(
                                s.notes ?? '—',
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/suppliers/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

final _suppliersProvider = FutureProvider<List<Supplier>>((ref) async {
  final db = ref.watch(databaseProvider);
  return db.select(db.suppliers).get();
});
