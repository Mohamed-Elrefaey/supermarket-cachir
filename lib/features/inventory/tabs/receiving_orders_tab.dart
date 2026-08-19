import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/printing/goods_receipt_print_widget.dart';
import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/goods_receiving/presentation/goods_receiving_body.dart';
import 'package:pos_supermarket/features/inventory/widgets/receiving_order_card.dart';
import 'package:pos_supermarket/features/inventory/widgets/receiving_order_detail_sheet.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

// ─── Filter chip enum ────────────────────────────────────────────────────────

enum ReceivingFilter { all, today, week, month }

const _filterLabels = <ReceivingFilter, String>{
  ReceivingFilter.all: 'الكل',
  ReceivingFilter.today: 'اليوم',
  ReceivingFilter.week: 'هذا الأسبوع',
  ReceivingFilter.month: 'هذا الشهر',
};

// ─── Stream provider — watches goods_receipts table ─────────────────────────

final goodsReceiptsStreamProvider =
    StreamProvider.autoDispose<List<GoodsReceipt>>((ref) {
      final db = ref.watch(databaseProvider);
      return (db.select(db.goodsReceipts)..orderBy([
            (r) => drift.OrderingTerm(
              expression: r.createdAt,
              mode: drift.OrderingMode.desc,
            ),
          ]))
          .watch();
    });

// Per-receipt items provider. Used by the detail sheet + total cost
// calculation; cached per receipt id so the cards can read without refetching.
final goodsReceiptItemsProvider = FutureProvider.autoDispose
    .family<List<GoodsReceiptItem>, int>((ref, receiptId) async {
      final db = ref.watch(databaseProvider);
      return (db.select(
        db.goodsReceiptItems,
      )..where((i) => i.receiptId.equals(receiptId))).get();
    });

// Supplier name lookup map.
final suppliersByIdProvider = FutureProvider<Map<int, String>>((ref) async {
  final db = ref.watch(databaseProvider);
  final rows = await db.select(db.suppliers).get();
  return {for (final s in rows) s.id: s.name};
});

// ─── Tab widget ─────────────────────────────────────────────────────────────

class ReceivingOrdersTab extends ConsumerStatefulWidget {
  const ReceivingOrdersTab({super.key});

  @override
  ConsumerState<ReceivingOrdersTab> createState() => _ReceivingOrdersTabState();
}

class _ReceivingOrdersTabState extends ConsumerState<ReceivingOrdersTab> {
  String _searchQuery = '';
  ReceivingFilter _filter = ReceivingFilter.all;
  int _page = 0;
  static const int _pageSize = 10;

  @override
  Widget build(BuildContext context) {
    final receiptsAsync = ref.watch(goodsReceiptsStreamProvider);
    final suppliersAsync = ref.watch(suppliersByIdProvider);
    final suppliers = suppliersAsync.maybeWhen(
      data: (m) => m,
      orElse: () => const <int, String>{},
    );

    return Container(
      color: VelocityColors.surface,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Top row: search + new receipt button ────────────────────
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() {
                    _searchQuery = v.trim();
                    _page = 0;
                  }),
                  decoration: InputDecoration(
                    hintText: 'بحث برقم الإذن أو اسم المورد...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: VelocityColors.outlineVariant,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: VelocityColors.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () => _showNewReceiptDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('إذن استلام جديد'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: VelocityColors.secondary,
                  foregroundColor: VelocityColors.onSecondary,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // ── Filter chips ─────────────────────────────────────────────
          Row(
            children: ReceivingFilter.values.map((f) {
              final selected = _filter == f;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(_filterLabels[f]!),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _filter = f;
                    _page = 0;
                  }),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // ── List ─────────────────────────────────────────────────────
          Expanded(
            child: receiptsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (all) {
                final filtered = _applyFilters(all, suppliers);
                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      'لا توجد إذون استلام',
                      style: TextStyle(
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  );
                }
                final pageStart = _page * _pageSize;
                final pageEnd = (pageStart + _pageSize).clamp(
                  0,
                  filtered.length,
                );
                final pageItems = filtered.sublist(pageStart, pageEnd);

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: pageItems.length,
                        itemBuilder: (_, i) {
                          final r = pageItems[i];
                          final supplierName = r.supplierId == null
                              ? '—'
                              : (suppliers[r.supplierId] ?? '—');
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ReceivingOrderCard(
                              receipt: r,
                              supplierName: supplierName,
                              onViewDetails: () =>
                                  _showDetailSheet(context, r, supplierName),
                              onPrint: () =>
                                  _printReceipt(context, r, supplierName),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    _Pagination(
                      page: _page,
                      pageSize: _pageSize,
                      total: filtered.length,
                      onPrev: _page == 0 ? null : () => setState(() => _page--),
                      onNext: pageEnd >= filtered.length
                          ? null
                          : () => setState(() => _page++),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<GoodsReceipt> _applyFilters(
    List<GoodsReceipt> all,
    Map<int, String> suppliers,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final cutoff = switch (_filter) {
      ReceivingFilter.all => null,
      ReceivingFilter.today => todayStart,
      ReceivingFilter.week => todayStart.subtract(const Duration(days: 6)),
      ReceivingFilter.month => todayStart.subtract(const Duration(days: 29)),
    };

    return all.where((r) {
      if (cutoff != null && r.createdAt.isBefore(cutoff)) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final idStr = '#GR-${r.id.toString().padLeft(4, '0')}'.toLowerCase();
        final supplier =
            (r.supplierId == null ? '' : (suppliers[r.supplierId] ?? ''))
                .toLowerCase();
        if (!idStr.contains(q) && !supplier.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _showNewReceiptDialog(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (_, anim, __, c) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: FadeTransition(opacity: anim, child: c),
      ),
      pageBuilder: (_, __, ___) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: MediaQuery.of(context).size.width - 96 < 860
              ? MediaQuery.of(context).size.width - 96
              : 860,
          height: MediaQuery.of(context).size.height - 64 < 680
              ? MediaQuery.of(context).size.height - 64
              : 680,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: VelocityColors.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'إذن استلام جديد',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(child: GoodsReceivingBody()),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDetailSheet(
    BuildContext context,
    GoodsReceipt r,
    String supplierName,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          ReceivingOrderDetailSheet(receipt: r, supplierName: supplierName),
    );
  }

  Future<void> _printReceipt(
    BuildContext context,
    GoodsReceipt r,
    String supplierName,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final items = await ref.read(goodsReceiptItemsProvider(r.id).future);
    if (!context.mounted) return;
    final db = ref.read(databaseProvider);
    final products =
        await (db.select(db.products)..where(
              (p) =>
                  p.id.isIn(items.map((it) => it.productId).toSet().toList()),
            ))
            .get();
    final byId = {for (final p in products) p.id: p};

    final lines = items.map((it) {
      final p = byId[it.productId];
      return GoodsReceiptPrintLine(
        name: p?.nameAr ?? '#${it.productId}',
        isWeight: p?.type == 'weight',
        qtyUnits: it.qtyUnits,
        qtyGrams: it.qtyGrams,
        unitCost: it.unitCost,
        lineTotal: p?.type == 'weight'
            ? (it.qtyGrams * it.unitCost) ~/ 1000
            : it.qtyUnits * it.unitCost,
      );
    }).toList();

    final data = GoodsReceiptPrintData(
      storeName: settings.storeName,
      receiptId: r.id,
      supplierName: supplierName,
      createdAt: r.createdAt,
      lines: lines,
      totalCost: r.totalCost,
    );

    if (!context.mounted) return;
    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printGoodsReceiptAsImage(
      context,
      printerName,
      data,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '✓ تم إرسال الإذن للطباعة'),
        backgroundColor: err != null ? Colors.orange : Colors.green,
      ),
    );
  }
}

class _Pagination extends StatelessWidget {
  final int page;
  final int pageSize;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  const _Pagination({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();
    final from = page * pageSize + 1;
    final to = ((page + 1) * pageSize).clamp(0, total);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'عرض $from-$to من $total إذن',
          style: TextStyle(
            fontSize: 12,
            color: VelocityColors.onSurfaceVariant,
          ),
        ),
        Row(
          children: [
            OutlinedButton(onPressed: onPrev, child: const Text('السابق')),
            const SizedBox(width: 8),
            OutlinedButton(onPressed: onNext, child: const Text('التالي')),
          ],
        ),
      ],
    );
  }
}
