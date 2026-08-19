import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/core/widgets/admin_table.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';

import 'expiry_provider.dart';

class ExpiryScreen extends ConsumerWidget {
  const ExpiryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expiryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('إدارة الصلاحية')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? Center(child: Text(state.error!))
          : _buildContent(context, ref, state.group!),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ExpiryGroup g) {
    final rows = <_ExpiryRow>[
      ...g.expired.map((e) => _ExpiryRow(e: e, status: _Status.expired)),
      ...g.expiringWeek.map((e) => _ExpiryRow(e: e, status: _Status.week)),
      ...g.expiringMonth.map((e) => _ExpiryRow(e: e, status: _Status.month)),
    ];

    if (rows.isEmpty) {
      return const AdminEmpty(
        message: 'لا توجد منتجات قارب انتهاؤها أو منتهية',
      );
    }

    String qtyOf(ExpiryEntry e) {
      if (e.quantityUnits == null && e.quantityGrams == null) return '—';
      if (e.product.type == 'weight') {
        return '${((e.quantityGrams ?? 0) / 1000).toStringAsFixed(3)} كجم';
      }
      return '${e.quantityUnits ?? 0} قطعة';
    }

    return SingleChildScrollView(
      child: AdminDataTable(
        columns: const [
          DataColumn(label: Text('الاسم')),
          DataColumn(label: Text('الكود')),
          DataColumn(label: Text('الكمية')),
          DataColumn(label: Text('تاريخ الانتهاء')),
          DataColumn(label: Text('الحالة')),
          DataColumn(label: Text('')),
        ],
        rows: rows.map((r) {
          final e = r.e;
          final exp = e.expiryDate;
          final dateStr =
              '${exp.year}/${exp.month.toString().padLeft(2, '0')}/${exp.day.toString().padLeft(2, '0')}';
          final daysLeft = exp.difference(TimeUtils.egyptNow()).inDays;

          return DataRow(
            cells: [
              DataCell(
                Text(
                  e.product.nameAr,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              DataCell(Text(e.product.sku)),
              DataCell(Text(qtyOf(e))),
              DataCell(Text(dateStr)),
              DataCell(_StatusBadge(status: r.status, daysLeft: daysLeft)),
              DataCell(
                r.status == _Status.expired
                    ? TextButton.icon(
                        onPressed: () => _markExpired(ref, context, e),
                        icon: const Icon(
                          Icons.delete,
                          size: 14,
                          color: Colors.red,
                        ),
                        label: const Text(
                          'تالف',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      )
                    : const SizedBox(),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Future<void> _markExpired(
    WidgetRef ref,
    BuildContext context,
    ExpiryEntry e,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('تأكيد: ${e.product.nameAr}'),
        content: Text(
          e.batchId != null
              ? 'سيتم نقل كمية هذه الدفعة إلى التالف. هل أنت متأكد؟'
              : 'سيتم نقل جميع أرصدة هذا المنتج إلى التالف. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final userId = ref.read(authProvider).user?.id ?? 1;
    final notifier = ref.read(expiryProvider.notifier);
    final error = e.batchId != null
        ? await notifier.markBatchExpired(
            e.batchId!,
            e.product.id,
            e.quantityUnits ?? 0,
            e.quantityGrams ?? 0,
            userId,
          )
        : await notifier.markExpired(e.product.id, userId);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'تم نقل ${e.product.nameAr} إلى التالف'),
          backgroundColor: error != null ? Colors.red : Colors.green,
        ),
      );
    }
  }
}

enum _Status { expired, week, month }

class _ExpiryRow {
  final ExpiryEntry e;
  final _Status status;
  const _ExpiryRow({required this.e, required this.status});
}

class _StatusBadge extends StatelessWidget {
  final _Status status;
  final int daysLeft;
  const _StatusBadge({required this.status, required this.daysLeft});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      _Status.expired => (
        'منتهي',
        const Color(0xFFFEE2E2),
        const Color(0xFFB91C1C),
      ),
      _Status.week => (
        'باقي $daysLeft يوم',
        VelocityColors.warningContainer,
        VelocityColors.onWarningContainer,
      ),
      _Status.month => (
        'باقي $daysLeft يوم',
        const Color(0xFFFEF9C3),
        const Color(0xFF854D0E),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
