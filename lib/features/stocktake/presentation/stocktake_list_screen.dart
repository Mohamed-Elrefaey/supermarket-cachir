import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/widgets/admin_table.dart';

import 'stocktake_notifier.dart';

class StocktakeListScreen extends ConsumerWidget {
  const StocktakeListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stocktakeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('جرد المخزون')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(child: Text('خطأ: ${state.error}'))
          : state.stocktakes.isEmpty
          ? const AdminEmpty(message: 'لا توجد جرديات')
          : SingleChildScrollView(
              child: AdminDataTable(
                columns: const [
                  DataColumn(label: Text('رقم الجرد')),
                  DataColumn(label: Text('التاريخ')),
                  DataColumn(label: Text('الموقع')),
                  DataColumn(label: Text('الحالة')),
                ],
                rows: state.stocktakes.map((s) {
                  final d = s.createdAt;
                  final date =
                      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                  final isCompleted = s.status == 'completed';
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          '#${s.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(date)),
                      DataCell(
                        Text(
                          s.location == 'stockroom' ? 'المخزن' : 'السوبرماركت',
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? const Color(0xFFDCFCE7)
                                : VelocityColors.warningContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isCompleted ? 'مكتمل' : 'مسودة',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isCompleted
                                  ? const Color(0xFF166534)
                                  : VelocityColors.onWarningContainer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await context.push('/inventory/stocktake/add');
          ref.invalidate(stocktakeProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
