import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'stocktake_notifier.dart';

class AddStocktakeScreen extends ConsumerStatefulWidget {
  const AddStocktakeScreen({super.key});

  @override
  ConsumerState<AddStocktakeScreen> createState() => _AddStocktakeScreenState();
}

class _AddStocktakeScreenState extends ConsumerState<AddStocktakeScreen> {
  String _location = AppConstants.stockroomLocation;
  final _searchCtrl = TextEditingController();
  List<Product> _searchResults = [];
  final List<StocktakeItemEntry> _entries = [];
  bool _isSaving = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _search(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    final db = ref.read(databaseProvider);
    final results =
        await (db.select(db.products)
              ..where(
                (p) =>
                    (p.nameAr.contains(query) | p.sku.contains(query)) &
                    // Untracked weight products have no stock to count.
                    (p.type.equals('weight').not() |
                        p.tracksInventory.equals(true)),
              )
              ..limit(10))
            .get();
    setState(() => _searchResults = results);
  }

  Future<void> _addProduct(Product product) async {
    _searchCtrl.clear();
    _searchResults = [];

    final existing = _entries.where((e) => e.product.id == product.id);
    if (existing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('المنتج مضاف بالفعل'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final notifier = ref.read(stocktakeProvider.notifier);
    final balance = await notifier.getBalance(product.id, _location);

    setState(() {
      _entries.add(
        StocktakeItemEntry(
          product: product,
          expectedUnits: balance?.quantityUnits ?? 0,
          expectedGrams: balance?.quantityGrams ?? 0,
          countedUnits: balance?.quantityUnits ?? 0,
          countedGrams: balance?.quantityGrams ?? 0,
        ),
      );
    });
  }

  Future<void> _complete() async {
    if (_entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أضف منتج واحد على الأقل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final userId = ref.read(authProvider).user?.id ?? 1;
    final notifier = ref.read(stocktakeProvider.notifier);

    final stocktakeId = await notifier.createDraft(_location, userId);
    if (stocktakeId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('فشل إنشاء الجرد'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
      }
      return;
    }

    final error = await notifier.completeStocktake(
      stocktakeId,
      _location,
      _entries,
      userId,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'تم إتمام الجرد بنجاح'),
          backgroundColor: error != null ? Colors.red : Colors.green,
        ),
      );
      if (error == null)
        Navigator.pop(context);
      else
        setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('جرد جديد')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'stockroom', label: Text('المخزن')),
                    ButtonSegment(
                      value: 'supermarket',
                      label: Text('السوبرماركت'),
                    ),
                  ],
                  selected: {_location},
                  onSelectionChanged: (v) {
                    setState(() {
                      _location = v.first;
                      _entries.clear();
                    });
                  },
                ),
                const SizedBox(height: 12),
                Autocomplete<Product>(
                  optionsBuilder: (text) async {
                    if (text.text.isEmpty) return [];
                    final db = ref.read(databaseProvider);
                    return (db.select(db.products)
                          ..where(
                            (p) =>
                                (p.nameAr.contains(text.text) |
                                    p.sku.contains(text.text)) &
                                (p.type.equals('weight').not() |
                                    p.tracksInventory.equals(true)),
                          )
                          ..limit(10))
                        .get();
                  },
                  displayStringForOption: (p) =>
                      '${p.nameAr}  •  ${MoneyUtils.format(p.sellPrice)}',
                  onSelected: (p) => _addProduct(p),
                  fieldViewBuilder: (_, ctrl, focusNode, onSubmit) {
                    return TextField(
                      controller: ctrl,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        hintText: 'ابحث عن منتج...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: _search,
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: _entries.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'اختر موقعاً وأضف منتجات للجرد',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _entries.length,
                    itemBuilder: (_, i) => _EntryCard(
                      entry: _entries[i],
                      onUnitsChanged: (v) =>
                          setState(() => _entries[i].countedUnits = v),
                      onGramsChanged: (v) =>
                          setState(() => _entries[i].countedGrams = v),
                      onRemove: () => setState(() => _entries.removeAt(i)),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _entries.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _complete,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(_isSaving ? 'جاري الحفظ...' : 'إتمام الجرد'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final StocktakeItemEntry entry;
  final ValueChanged<int> onUnitsChanged;
  final ValueChanged<int> onGramsChanged;
  final VoidCallback onRemove;

  const _EntryCard({
    required this.entry,
    required this.onUnitsChanged,
    required this.onGramsChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasVariance = entry.varianceUnits != 0 || entry.varianceGrams != 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.product.nameAr,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: onRemove,
                  color: Colors.red.shade300,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'المتوفر: ${entry.expectedUnits} قطعة, ${entry.expectedGrams} جم',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'العدد',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(
                      text: entry.countedUnits.toString(),
                    ),
                    onChanged: (v) => onUnitsChanged(int.tryParse(v) ?? 0),
                  ),
                ),
                const SizedBox(width: 8),
                if (entry.product.type == 'weight')
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        labelText: 'الوزن (جم)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                      controller: TextEditingController(
                        text: entry.countedGrams.toString(),
                      ),
                      onChanged: (v) => onGramsChanged(int.tryParse(v) ?? 0),
                    ),
                  ),
                if (hasVariance)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'الفارق',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          '${entry.varianceUnits >= 0 ? '+' : ''}${entry.varianceUnits}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: entry.varianceUnits == 0
                                ? Colors.grey
                                : Colors.red,
                          ),
                        ),
                      ],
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
