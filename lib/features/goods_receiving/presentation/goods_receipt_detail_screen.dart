import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/product_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

import 'goods_receipt_notifier.dart';

class GoodsReceiptDetailScreen extends ConsumerStatefulWidget {
  final int id;
  const GoodsReceiptDetailScreen({super.key, required this.id});

  @override
  ConsumerState<GoodsReceiptDetailScreen> createState() =>
      _GoodsReceiptDetailScreenState();
}

class _GoodsReceiptDetailScreenState
    extends ConsumerState<GoodsReceiptDetailScreen> {
  GoodsReceipt? _receipt;
  List<GoodsReceiptItem> _items = [];
  Map<int, Product> _products = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    final receipts = await (db.select(
      db.goodsReceipts,
    )..where((r) => r.id.equals(widget.id))).get();
    if (receipts.isEmpty) {
      setState(() => _loading = false);
      return;
    }

    _receipt = receipts.first;
    _items = await ref.read(goodsReceiptProvider.notifier).getItems(widget.id);

    final productIds = _items.map((i) => i.productId).toSet();
    for (final pid in productIds) {
      final dao = ProductDao(db);
      final p = await dao.getById(pid);
      if (p != null) _products[pid] = p;
    }

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الإذن')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_receipt == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الإذن')),
        body: const Center(child: Text('الإذن غير موجود')),
      );
    }

    final receipt = _receipt!;
    final date =
        '${receipt.createdAt.year}/${receipt.createdAt.month.toString().padLeft(2, '0')}/${receipt.createdAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: Text('إذن #${receipt.id}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('التاريخ', date),
                  _label(
                    'مصدر الدفع',
                    receipt.fromDrawer ? 'من الدرج' : 'خارجي',
                  ),
                  if (receipt.fromDrawer)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'سيتم خصم التكلفة من الوردية عند الإغلاق',
                        style: TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'التكلفة الإجمالية',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        MoneyUtils.format(receipt.totalCost),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('المنتجات', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ..._items.map((item) {
            final product = _products[item.productId];
            return Card(
              margin: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                title: Text(product?.nameAr ?? 'منتج #${item.productId}'),
                subtitle: Text('الباركود: ${product?.sku ?? '—'}'),
                trailing: Text(
                  'الكمية: ${item.qtyUnits}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _label(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text('$title: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }
}
