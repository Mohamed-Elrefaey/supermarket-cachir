import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';

import 'transfer_notifier.dart';

class _LineItem {
  Product? product;
  int qtyUnits = 0;
  int qtyGrams = 0;
  int currentStockUnits = 0;
  int currentStockGrams = 0;

  bool get isValid => product != null && (qtyUnits > 0 || qtyGrams > 0);

  String get stockLabel {
    final parts = <String>[];
    if (currentStockUnits > 0) parts.add('$currentStockUnits قطعة');
    if (currentStockGrams > 0)
      parts.add('${(currentStockGrams / 1000).toStringAsFixed(3)} كجم');
    return parts.isEmpty ? 'بدون رصيد' : parts.join(' • ');
  }
}

class AddTransferScreen extends ConsumerStatefulWidget {
  const AddTransferScreen({super.key});

  @override
  ConsumerState<AddTransferScreen> createState() => _AddTransferScreenState();
}

class _AddTransferScreenState extends ConsumerState<AddTransferScreen> {
  final _notesCtrl = TextEditingController();
  final _items = <_LineItem>[_LineItem()];
  List<Product> _allProducts = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final db = ref.read(databaseProvider);
    final all = await (db.select(
      db.products,
    )..where((p) => p.isActive.equals(true))).get();
    // Exclude untracked weight products — they have no inventory to transfer.
    setState(
      () => _allProducts = all
          .where((p) => p.type != 'weight' || p.tracksInventory)
          .toList(),
    );
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحويل جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            Text('المنتجات', style: Theme.of(context).textTheme.titleMedium),
            Text(
              'تحويل من المخزن إلى السوبرماركت',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            ..._items.asMap().entries.map(
              (entry) => _ItemCard(
                index: entry.key,
                item: entry.value,
                products: _allProducts,
                notifier: ref.read(transferProvider.notifier),
                onChanged: () => setState(() {}),
                onRemove: _items.length > 1
                    ? () => setState(() => _items.removeAt(entry.key))
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => setState(() => _items.add(_LineItem())),
              icon: const Icon(Icons.add),
              label: const Text('إضافة منتج'),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('تنفيذ التحويل'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_items.every((i) => !i.isValid)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أضف منتج واحد صحيح على الأقل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final userId = ref.read(authProvider).user?.id ?? 1;
    final error = await ref
        .read(transferProvider.notifier)
        .createTransfer(
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          userId: userId,
          items: _items
              .where((i) => i.isValid)
              .map(
                (i) => TransferLineItem(
                  productId: i.product!.id,
                  productName: i.product!.nameAr,
                  qtyUnits: i.qtyUnits,
                  qtyGrams: i.qtyGrams,
                  currentStockUnits: i.currentStockUnits,
                  currentStockGrams: i.currentStockGrams,
                ),
              )
              .toList(),
        );

    setState(() => _isSaving = false);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم تنفيذ التحويل بنجاح')));
      if (context.mounted) context.pop();
    }
  }
}

class _ItemCard extends StatelessWidget {
  final int index;
  final _LineItem item;
  final List<Product> products;
  final TransferNotifier notifier;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  const _ItemCard({
    required this.index,
    required this.item,
    required this.products,
    required this.notifier,
    required this.onChanged,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'المنتج ${index + 1}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                if (item.product != null)
                  Text(
                    ' • ${item.stockLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const Spacer(),
                if (onRemove != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: onRemove,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Autocomplete<Product>(
              optionsBuilder: (text) {
                if (text.text.isEmpty) return products;
                return products.where(
                  (p) =>
                      p.nameAr.contains(text.text) || p.sku.contains(text.text),
                );
              },
              displayStringForOption: (p) => '${p.nameAr} (${p.sku})',
              onSelected: (p) async {
                item.product = p;
                final balance = await notifier.getStockBalance(p.id);
                item.currentStockUnits = balance?.quantityUnits ?? 0;
                item.currentStockGrams = balance?.quantityGrams ?? 0;
                onChanged();
              },
              fieldViewBuilder: (_, controller, focusNode, onSubmit) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(
                    labelText: 'ابحث عن منتج',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (_) => onSubmit(),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'الكمية (قطعة)',
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => item.qtyUnits = int.tryParse(v) ?? 0,
                  ),
                ),
                const SizedBox(width: 8),
                if (item.product?.type == 'weight')
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        labelText: 'الوزن (كجم)',
                        isDense: true,
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => item.qtyGrams =
                          ((double.tryParse(v) ?? 0) * 1000).round(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
