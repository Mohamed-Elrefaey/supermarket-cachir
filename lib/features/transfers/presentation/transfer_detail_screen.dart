import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/product_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

import 'transfer_notifier.dart';

class TransferDetailScreen extends ConsumerStatefulWidget {
  final int id;
  const TransferDetailScreen({super.key, required this.id});

  @override
  ConsumerState<TransferDetailScreen> createState() =>
      _TransferDetailScreenState();
}

class _TransferDetailScreenState extends ConsumerState<TransferDetailScreen> {
  Transfer? _transfer;
  List<TransferItem> _items = [];
  Map<int, Product> _products = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(databaseProvider);
    final transfers = await (db.select(
      db.transfers,
    )..where((t) => t.id.equals(widget.id))).get();
    if (transfers.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    _transfer = transfers.first;

    _items = await ref.read(transferProvider.notifier).getItems(widget.id);

    final dao = ProductDao(db);
    for (final pid in _items.map((i) => i.productId).toSet()) {
      final p = await dao.getById(pid);
      if (p != null) _products[pid] = p;
    }

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل التحويل')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_transfer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل التحويل')),
        body: const Center(child: Text('التحويل غير موجود')),
      );
    }

    final t = _transfer!;
    final date =
        '${t.createdAt.year}/${t.createdAt.month.toString().padLeft(2, '0')}/${t.createdAt.day.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: Text('تحويل #${t.id}')),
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
                  _label('ملاحظات', t.notes ?? '—'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'المنتجات المنقولة',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ..._items.map((item) {
            final product = _products[item.productId];
            return Card(
              margin: const EdgeInsets.only(bottom: 4),
              child: ListTile(
                title: Text(product?.nameAr ?? 'منتج #${item.productId}'),
                subtitle: Row(
                  children: [
                    if (item.qtyUnits > 0) Text('${item.qtyUnits} قطعة • '),
                    if (item.qtyGrams > 0)
                      Text('${(item.qtyGrams / 1000).toStringAsFixed(3)} كجم'),
                  ],
                ),
                trailing: const Icon(Icons.arrow_forward, color: Colors.blue),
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
