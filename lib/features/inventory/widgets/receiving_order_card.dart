import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/features/inventory/tabs/receiving_orders_tab.dart';

class ReceivingOrderCard extends ConsumerWidget {
  final GoodsReceipt receipt;
  final String supplierName;
  final VoidCallback onViewDetails;
  final VoidCallback onPrint;

  const ReceivingOrderCard({
    super.key,
    required this.receipt,
    required this.supplierName,
    required this.onViewDetails,
    required this.onPrint,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(goodsReceiptItemsProvider(receipt.id));
    final d = receipt.createdAt;
    final dateStr =
        '${d.day} يونيو ${d.year} — ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ─────────────────────────────────────────────
          Row(
            children: [
              Text(
                'إذن #GR-${receipt.id.toString().padLeft(4, '0')}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 12,
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'المورد: $supplierName',
            style: TextStyle(
              fontSize: 13,
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Divider(height: 18, color: VelocityColors.outlineVariant),

          // ── Stats row ──────────────────────────────────────────────
          itemsAsync.when(
            loading: () => const SizedBox(
              height: 16,
              child: Center(child: LinearProgressIndicator(minHeight: 1.5)),
            ),
            error: (e, _) =>
                Text('—', style: TextStyle(color: VelocityColors.error)),
            data: (items) {
              final itemCount = items.length;
              final totalUnits = items.fold<int>(0, (s, it) => s + it.qtyUnits);
              final totalGrams = items.fold<int>(0, (s, it) => s + it.qtyGrams);
              final qtyStr = totalGrams > 0
                  ? '$totalUnits قطعة + ${(totalGrams / 1000).toStringAsFixed(3)} كجم'
                  : '$totalUnits قطعة';
              return Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _Stat(label: 'عدد الأصناف', value: '$itemCount منتج'),
                  _Stat(label: 'إجمالي الكميات', value: qtyStr),
                  _Stat(
                    label: 'الإجمالي',
                    value: '${MoneyUtils.format(receipt.totalCost)}',
                    bold: true,
                  ),
                ],
              );
            },
          ),

          Divider(height: 18, color: VelocityColors.outlineVariant),

          // ── Actions ────────────────────────────────────────────────
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onViewDetails,
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('عرض التفاصيل'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onPrint,
                icon: const Icon(Icons.print_outlined, size: 16),
                label: const Text('طباعة الإذن'),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Stat({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12,
            color: VelocityColors.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: VelocityColors.onSurface,
          ),
        ),
      ],
    );
  }
}
