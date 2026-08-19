import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/printing/stocktake_print_widget.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/carton_piece_input.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

// ─── Enums ───────────────────────────────────────────────────────────────────

enum StocktakeLocationChoice { supermarket, stockroom, both }

enum StocktakeScope { full, partial }

const _locationLabels = <StocktakeLocationChoice, String>{
  StocktakeLocationChoice.supermarket: 'السوبر ماركت',
  StocktakeLocationChoice.stockroom: 'المخزن',
  StocktakeLocationChoice.both: 'الاثنين معاً',
};

// ─── In-flow view model ─────────────────────────────────────────────────────

/// One row in the counting form. For dual-location stocktake we create two
/// entries per product (one per location) — kept as separate rows so each
/// has its own input controller and variance.
class _CountRow {
  final Product product;
  final String location; // 'supermarket' or 'stockroom'
  final int expectedUnits;
  final int expectedGrams;
  int countedUnits;
  int countedGrams;
  late final TextEditingController ctrl;
  bool get isWeight => product.type == 'weight';

  /// Carton counting only applies to stockroom counts of carton products.
  /// Supermarket counts are always in pieces (per spec).
  bool get isCarton =>
      !isWeight &&
      location == AppConstants.stockroomLocation &&
      hasCartonConcept(product.piecesPerCarton);

  int get varianceUnits => countedUnits - expectedUnits;
  int get varianceGrams => countedGrams - expectedGrams;
  int get varianceValue {
    if (isWeight) return (varianceGrams * product.costPrice) ~/ 1000;
    return varianceUnits * product.costPrice;
  }

  _CountRow({
    required this.product,
    required this.location,
    required this.expectedUnits,
    required this.expectedGrams,
  }) : countedUnits = expectedUnits,
       countedGrams = expectedGrams {
    ctrl = TextEditingController(
      text: isWeight
          ? (expectedGrams / 1000).toStringAsFixed(3)
          : expectedUnits.toString(),
    );
  }

  void parseFromController() {
    // Carton rows write `countedUnits` directly from the CartonPieceInput
    // callback — there's no text controller to parse.
    if (isCarton) return;
    final raw = ctrl.text.trim();
    if (isWeight) {
      final kg = double.tryParse(raw) ?? 0.0;
      countedGrams = (kg * 1000).round();
      countedUnits = 0;
    } else {
      countedUnits = int.tryParse(raw) ?? 0;
      countedGrams = 0;
    }
  }
}

// ─── History providers ─────────────────────────────────────────────────────

final _stocktakeHistoryProvider = StreamProvider.autoDispose<List<Stocktake>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.stocktakes)..orderBy([
        (s) => drift.OrderingTerm(
          expression: s.createdAt,
          mode: drift.OrderingMode.desc,
        ),
      ]))
      .watch();
});

/// View model for a single stocktake item enriched with product data.
class _ItemView {
  final StocktakeItem item;
  final Product? product;

  const _ItemView({required this.item, this.product});

  bool get isWeight => product?.type == 'weight';
  int get varianceNum => isWeight ? item.varianceGrams : item.varianceUnits;
  bool get hasVariance => varianceNum != 0;

  int get varianceValue {
    if (product == null) return 0;
    if (isWeight) return (item.varianceGrams * product!.costPrice) ~/ 1000;
    return item.varianceUnits * product!.costPrice;
  }

  String get locationLabel => switch (item.location) {
    AppConstants.supermarketLocation => 'ماركت',
    AppConstants.stockroomLocation => 'مخزن',
    _ => item.location ?? '—',
  };

  String _fmt(int g) => '${(g / 1000).toStringAsFixed(3)} كجم';

  String get expectedStr =>
      isWeight ? _fmt(item.expectedQtyGrams) : '${item.expectedQtyUnits} قطعة';

  String get countedStr =>
      isWeight ? _fmt(item.countedQtyGrams) : '${item.countedQtyUnits} قطعة';

  String get varianceStr {
    if (!hasVariance) return '—';
    final v = varianceNum;
    if (isWeight) {
      return '${v > 0 ? '+' : ''}${(v / 1000).toStringAsFixed(3)} كجم';
    }
    return '${v > 0 ? '+' : ''}$v قطعة';
  }
}

/// Loads all items for one stocktake joined with product names.
final _stocktakeDetailProvider = FutureProvider.autoDispose
    .family<List<_ItemView>, int>((ref, stocktakeId) async {
      final db = ref.watch(databaseProvider);
      final items =
          await (db.select(db.stocktakeItems)
                ..where((i) => i.stocktakeId.equals(stocktakeId))
                ..orderBy([(i) => drift.OrderingTerm(expression: i.id)]))
              .get();
      final products = await db.select(db.products).get();
      final pm = {for (final p in products) p.id: p};
      return items
          .map((i) => _ItemView(item: i, product: pm[i.productId]))
          .toList();
    });

// ─── Tab widget ────────────────────────────────────────────────────────────

class StocktakeTab extends ConsumerStatefulWidget {
  const StocktakeTab({super.key});

  @override
  ConsumerState<StocktakeTab> createState() => _StocktakeTabState();
}

class _StocktakeTabState extends ConsumerState<StocktakeTab> {
  // Config state
  StocktakeLocationChoice _locationChoice = StocktakeLocationChoice.supermarket;
  StocktakeScope _scope = StocktakeScope.full;
  String _pickerSearch = '';
  Set<int> _selectedProductIds = {};

  // Counting state
  List<_CountRow> _rows = const [];
  bool _counting = false;
  bool _submitting = false;

  // ── helpers ─────────────────────────────────────────────────────────────

  List<String> get _selectedLocations => switch (_locationChoice) {
    StocktakeLocationChoice.supermarket => [AppConstants.supermarketLocation],
    StocktakeLocationChoice.stockroom => [AppConstants.stockroomLocation],
    StocktakeLocationChoice.both => [
      AppConstants.supermarketLocation,
      AppConstants.stockroomLocation,
    ],
  };

  Future<void> _startCount() async {
    final db = ref.read(databaseProvider);
    final allProducts = await db.select(db.products).get();
    final allBalances = await db.select(db.stockBalances).get();

    // Filter products by scope
    final selectedProducts = _scope == StocktakeScope.full
        ? allProducts
        : allProducts.where((p) => _selectedProductIds.contains(p.id)).toList();

    final rows = <_CountRow>[];
    for (final loc in _selectedLocations) {
      for (final p in selectedProducts) {
        final bal = allBalances.firstWhere(
          (b) => b.productId == p.id && b.location == loc,
          orElse: () => StockBalance(
            productId: p.id,
            location: loc,
            quantityUnits: 0,
            quantityGrams: 0,
          ),
        );
        // Skip products with no balance row at full scope (avoid noise).
        // Always include partial picks even if balance = 0.
        if (_scope == StocktakeScope.full &&
            bal.quantityUnits == 0 &&
            bal.quantityGrams == 0) {
          continue;
        }
        rows.add(
          _CountRow(
            product: p,
            location: loc,
            expectedUnits: bal.quantityUnits,
            expectedGrams: bal.quantityGrams,
          ),
        );
      }
    }
    setState(() {
      _rows = rows;
      _counting = true;
    });
  }

  void _cancelCount() {
    for (final r in _rows) {
      r.ctrl.dispose();
    }
    setState(() {
      _rows = const [];
      _counting = false;
    });
  }

  Future<void> _showConfirmAndSubmit() async {
    // Sync inputs to model
    for (final r in _rows) {
      r.parseFromController();
    }
    final variances = _rows
        .where((r) => r.isWeight ? r.varianceGrams != 0 : r.varianceUnits != 0)
        .toList();
    final shortageValue = variances
        .where((r) => r.varianceValue < 0)
        .fold<int>(0, (s, r) => s + r.varianceValue);
    final overageValue = variances
        .where((r) => r.varianceValue > 0)
        .fold<int>(0, (s, r) => s + r.varianceValue);
    final netValue = shortageValue + overageValue;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الجرد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الموقع: ${_locationLabels[_locationChoice]}'),
            Text(
              'النطاق: ${_scope == StocktakeScope.full ? "جرد كامل" : "تحديد منتجات"} (${_rows.length} صف)',
            ),
            const Divider(),
            Text('✅ مطابقة: ${_rows.length - variances.length}'),
            Text('⚠️ بفروقات: ${variances.length}'),
            Text('📉 عجز: ${MoneyUtils.formatInvoice(shortageValue)} ج.م'),
            Text('📈 زيادة: ${MoneyUtils.formatInvoice(overageValue)} ج.م'),
            Text(
              '💰 صافي الفرق: ${MoneyUtils.formatInvoice(netValue)} ج.م',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: netValue < 0 ? Colors.red : Colors.green,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'سيتم تحديث أرصدة المخزون لتطابق الكميات الفعلية. لا يمكن التراجع.',
              style: TextStyle(
                fontSize: 12,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _submitting = true);
    final userId = ref.read(authProvider).user?.id ?? 1;
    final db = ref.read(databaseProvider);
    final stockDao = ref.read(stockDaoProvider);
    final movementDao = ref.read(movementDaoProvider);

    int? newStocktakeId;
    try {
      await db.transaction(() async {
        // 1. Header row — comma-separated locations
        final id = await db
            .into(db.stocktakes)
            .insert(
              StocktakesCompanion.insert(
                location: _selectedLocations.join(','),
                createdBy: userId,
                status: const drift.Value('completed'),
                completedAt: drift.Value(DateTime.now()),
              ),
            );
        newStocktakeId = id;

        // 2. Per-row stocktake_item + balance adjust + movement (variance only)
        for (final r in _rows) {
          await db
              .into(db.stocktakeItems)
              .insert(
                StocktakeItemsCompanion.insert(
                  stocktakeId: id,
                  productId: r.product.id,
                  location: drift.Value(r.location),
                  expectedQtyUnits: drift.Value(r.expectedUnits),
                  expectedQtyGrams: drift.Value(r.expectedGrams),
                  countedQtyUnits: drift.Value(r.countedUnits),
                  countedQtyGrams: drift.Value(r.countedGrams),
                  varianceUnits: drift.Value(r.varianceUnits),
                  varianceGrams: drift.Value(r.varianceGrams),
                ),
              );

          final hasVar = r.isWeight
              ? r.varianceGrams != 0
              : r.varianceUnits != 0;
          if (hasVar) {
            await stockDao.setBalance(
              r.product.id,
              r.location,
              units: r.countedUnits,
              grams: r.countedGrams,
            );
            await movementDao.insert(
              StockMovementsCompanion.insert(
                productId: r.product.id,
                location: r.location,
                type: StockMovementType.stocktakeAdjust.name,
                qtyUnits: drift.Value(r.varianceUnits),
                qtyGrams: drift.Value(r.varianceGrams),
                refStocktakeId: drift.Value(id),
                createdBy: userId,
              ),
            );
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل اعتماد الجرد: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // 3. Print report
    if (newStocktakeId != null && mounted) {
      await _printReport(newStocktakeId!, variances, netValue);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✓ تم اعتماد الجرد وتحديث الأرصدة'),
        backgroundColor: Colors.green,
      ),
    );
    // Reset to step 1
    for (final r in _rows) {
      r.ctrl.dispose();
    }
    setState(() {
      _rows = const [];
      _counting = false;
      _submitting = false;
      _selectedProductIds = {};
    });
  }

  Future<void> _printReport(
    int stocktakeId,
    List<_CountRow> variances,
    int netValue,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) return;

    final printer = ref.read(receiptPrinterProvider);
    final data = StocktakePrintData(
      storeName: settings.storeName,
      stocktakeId: stocktakeId,
      locations: _selectedLocations,
      scope: _scope == StocktakeScope.full ? 'full' : 'partial',
      createdAt: DateTime.now(),
      totalProductCount: _rows.length,
      varianceCount: variances.length,
      totalVarianceValue: netValue,
      lines: variances
          .map(
            (r) => StocktakePrintLine(
              name: r.product.nameAr,
              location: r.location,
              isWeight: r.isWeight,
              expectedUnits: r.expectedUnits,
              expectedGrams: r.expectedGrams,
              countedUnits: r.countedUnits,
              countedGrams: r.countedGrams,
              varianceValue: r.varianceValue,
            ),
          )
          .toList(),
    );
    await printer.printStocktakeAsImage(context, printerName, data);
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_counting) return _buildCountingView();
    return _buildConfigView();
  }

  Widget _buildConfigView() {
    return Container(
      color: VelocityColors.surface,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // ── Config card ──────────────────────────────────────────────
          Material(
            color: VelocityColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  VelocityDims.borderRadiusFull,
                ),
                border: Border.all(color: VelocityColors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📋 جرد جديد',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const Divider(height: 24),
                  const Text(
                    '1. اختر الموقع:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: StocktakeLocationChoice.values.map((c) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: c == StocktakeLocationChoice.values.last
                                ? 0
                                : 10,
                          ),
                          child: _ChoiceCard(
                            icon: c == StocktakeLocationChoice.supermarket
                                ? Icons.storefront_outlined
                                : c == StocktakeLocationChoice.stockroom
                                ? Icons.warehouse_outlined
                                : Icons.compare_arrows,
                            label: _locationLabels[c]!,
                            selected: _locationChoice == c,
                            onTap: () => setState(() {
                              _locationChoice = c;
                              _selectedProductIds = {};
                            }),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '2. نطاق الجرد:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ChoiceCard(
                          icon: Icons.inventory_2_outlined,
                          label: 'جرد كامل',
                          sub: 'جميع المنتجات في الموقع',
                          selected: _scope == StocktakeScope.full,
                          onTap: () =>
                              setState(() => _scope = StocktakeScope.full),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ChoiceCard(
                          icon: Icons.search,
                          label: 'تحديد منتجات',
                          sub: 'اختيار محدد',
                          selected: _scope == StocktakeScope.partial,
                          onTap: () =>
                              setState(() => _scope = StocktakeScope.partial),
                        ),
                      ),
                    ],
                  ),
                  if (_scope == StocktakeScope.partial) ...[
                    const Divider(height: 24),
                    _buildPicker(),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed:
                          (_scope == StocktakeScope.partial &&
                              _selectedProductIds.isEmpty)
                          ? null
                          : _startCount,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('بدء الجرد'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VelocityColors.secondary,
                        foregroundColor: VelocityColors.onSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // ── History ──────────────────────────────────────────────────
          const Text(
            'سجل الجرد السابق',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Consumer(
            builder: (_, ref, __) {
              final hist = ref.watch(_stocktakeHistoryProvider);
              return hist.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('خطأ: $e'),
                data: (list) {
                  if (list.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'لا توجد جرديات سابقة',
                          style: TextStyle(
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: list
                        .map((s) => _HistoryRow(stocktake: s))
                        .toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPicker() {
    return Consumer(
      builder: (_, ref, __) {
        final allProducts = ref.watch(_productsForPickerProvider);
        return allProducts.when(
          loading: () => const SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('خطأ: $e'),
          data: (products) {
            final filtered = _pickerSearch.isEmpty
                ? products
                : products.where((p) {
                    final q = _pickerSearch.toLowerCase();
                    return p.nameAr.toLowerCase().contains(q) ||
                        p.sku.toLowerCase().contains(q);
                  }).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختر المنتجات للجرد:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextField(
                  onChanged: (v) => setState(() => _pickerSearch = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'بحث بالاسم أو الباركود...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 240),
                  decoration: BoxDecoration(
                    border: Border.all(color: VelocityColors.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      final checked = _selectedProductIds.contains(p.id);
                      return CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          p.nameAr,
                          style: const TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          'كود: ${p.sku}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        value: checked,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _selectedProductIds.add(p.id);
                            } else {
                              _selectedProductIds.remove(p.id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'المنتجات المحددة: ${_selectedProductIds.length} من ${products.length}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setState(
                        () => _selectedProductIds = products
                            .map((p) => p.id)
                            .toSet(),
                      ),
                      child: const Text('تحديد الكل'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _selectedProductIds = {}),
                      child: const Text('إلغاء التحديد'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Counting view ────────────────────────────────────────────────────────

  Widget _buildCountingView() {
    final smRows = _rows
        .where((r) => r.location == AppConstants.supermarketLocation)
        .toList();
    final srRows = _rows
        .where((r) => r.location == AppConstants.stockroomLocation)
        .toList();

    return Container(
      color: VelocityColors.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Row(
              children: [
                Text(
                  'جرد: ${_locationLabels[_locationChoice]} — ${_rows.length} صف',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: _submitting ? null : _cancelCount,
                  child: const Text('إلغاء الجرد'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _showConfirmAndSubmit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _submitting ? 'جاري الاعتماد...' : 'مراجعة وتأكيد الجرد',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VelocityColors.secondary,
                    foregroundColor: VelocityColors.onSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                if (smRows.isNotEmpty) ...[
                  const _SectionHeader(
                    icon: Icons.storefront_outlined,
                    label: 'السوبر ماركت',
                  ),
                  ...smRows.map((r) => _CountFormRow(row: r)),
                ],
                if (srRows.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const _SectionHeader(
                    icon: Icons.warehouse_outlined,
                    label: 'المخزن',
                  ),
                  ...srRows.map((r) => _CountFormRow(row: r)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Choice card ────────────────────────────────────────────────────────────

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;
  const _ChoiceCard({
    required this.icon,
    required this.label,
    this.sub,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? VelocityColors.secondaryContainer
              : VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? VelocityColors.secondary
                : VelocityColors.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 28,
              color: selected
                  ? VelocityColors.onSecondaryContainer
                  : VelocityColors.onSurface,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected
                    ? VelocityColors.onSecondaryContainer
                    : VelocityColors.onSurface,
                fontFamily: 'NotoSansArabic',
              ),
            ),
            if (sub != null) ...[
              const SizedBox(height: 2),
              Text(
                sub!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Section header + count form row ───────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: VelocityColors.secondary, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const Expanded(child: Divider(indent: 12)),
        ],
      ),
    );
  }
}

class _CountFormRow extends StatefulWidget {
  final _CountRow row;
  const _CountFormRow({required this.row});

  @override
  State<_CountFormRow> createState() => _CountFormRowState();
}

class _CountFormRowState extends State<_CountFormRow> {
  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    final expStr = r.isWeight
        ? '${(r.expectedGrams / 1000).toStringAsFixed(3)} كجم'
        : r.isCarton
        ? '${CartonBreakdown(totalPieces: r.expectedUnits, piecesPerCarton: r.product.piecesPerCarton!).formatted}\n(${r.expectedUnits} قطعة)'
        : '${r.expectedUnits} قطعة';
    final varNum = r.isWeight ? r.varianceGrams : r.varianceUnits;
    final hasVar = varNum != 0;
    final varStr = r.isWeight
        ? '${varNum > 0 ? '+' : ''}${(varNum / 1000).toStringAsFixed(3)} كجم'
        : '${varNum > 0 ? '+' : ''}$varNum قطعة';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: hasVar
            ? VelocityColors.warningContainer
            : VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasVar
              ? const Color(0xFFFCD34D)
              : VelocityColors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.product.nameAr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'كود: ${r.product.sku}',
                  style: TextStyle(
                    fontSize: 11,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              expStr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
          ),
          if (r.isCarton)
            SizedBox(
              width: 240,
              child: CartonPieceInput(
                piecesPerCarton: r.product.piecesPerCarton!,
                maxTotalPieces: 1 << 30,
                initialCartons: r.expectedUnits ~/ r.product.piecesPerCarton!,
                initialLoosePieces:
                    r.expectedUnits % r.product.piecesPerCarton!,
                onTotalPiecesChanged: (total) => setState(() {
                  r.countedUnits = total;
                  r.countedGrams = 0;
                }),
              ),
            )
          else
            SizedBox(
              width: 120,
              child: TextField(
                controller: r.ctrl,
                textAlign: TextAlign.center,
                keyboardType: r.isWeight
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.number,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  suffixText: r.isWeight ? 'كجم' : null,
                ),
                onChanged: (_) => setState(() => r.parseFromController()),
              ),
            ),
          SizedBox(
            width: 100,
            child: Text(
              hasVar ? varStr : '0',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: hasVar ? const Color(0xFFB45309) : Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Products for picker ───────────────────────────────────────────────────

final _productsForPickerProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  return (db.select(db.products)
        ..where((p) => p.isActive.equals(true))
        ..orderBy([(p) => drift.OrderingTerm(expression: p.nameAr)]))
      .get();
});

// ─── History card ──────────────────────────────────────────────────────────

class _HistoryRow extends ConsumerStatefulWidget {
  final Stocktake stocktake;
  const _HistoryRow({required this.stocktake});

  @override
  ConsumerState<_HistoryRow> createState() => _HistoryRowState();
}

class _HistoryRowState extends ConsumerState<_HistoryRow> {
  bool _expanded = false;
  bool _showAll = false;
  bool _printing = false;

  String get _locLabel {
    final loc = widget.stocktake.location;
    if (loc.contains(',')) return 'سوبر ماركت + مخزن';
    if (loc == AppConstants.supermarketLocation) return 'السوبر ماركت';
    return 'المخزن';
  }

  String _fmtDate(DateTime d) {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}  $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stocktake;

    // Load detail whenever expanded (or for summary chips).
    final detailAsync = ref.watch(_stocktakeDetailProvider(s.id));

    // Stats computed from loaded items.
    int totalItems = 0;
    int varianceItems = 0;
    int netValue = 0;
    detailAsync.whenData((items) {
      totalItems = items.length;
      varianceItems = items.where((i) => i.hasVariance).length;
      netValue = items.fold(0, (sum, i) => sum + i.varianceValue);
    });

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _expanded
              ? VelocityColors.secondary
              : VelocityColors.outlineVariant,
          width: _expanded ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header row ──────────────────────────────────────────────
          InkWell(
            borderRadius: _expanded
                ? const BorderRadius.vertical(top: Radius.circular(14))
                : BorderRadius.circular(14),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: VelocityColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.fact_check_outlined,
                      color: Color(0xFF2563EB),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'جرد #ST-${s.id.toString().padLeft(3, '0')}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_fmtDate(s.createdAt)}  •  $_locLabel',
                          style: TextStyle(
                            fontSize: 11,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'مكتمل',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: VelocityColors.onSurfaceVariant,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),

          // ── Summary chips ────────────────────────────────────────────
          detailAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (e, _) => const SizedBox.shrink(),
            data: (_) => Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Row(
                children: [
                  _Chip(
                    icon: Icons.inventory_2_outlined,
                    label: '$totalItems منتج',
                    color: const Color(0xFF3B82F6),
                    bg: VelocityColors.surfaceContainerLow,
                  ),
                  const SizedBox(width: 8),
                  _Chip(
                    icon: Icons.compare_arrows,
                    label: '$varianceItems فرق',
                    color: varianceItems > 0
                        ? const Color(0xFFB45309)
                        : const Color(0xFF166534),
                    bg: varianceItems > 0
                        ? VelocityColors.warningContainer
                        : const Color(0xFFDCFCE7),
                  ),
                  const SizedBox(width: 8),
                  _Chip(
                    icon: netValue < 0
                        ? Icons.trending_down
                        : Icons.trending_up,
                    label:
                        '${netValue >= 0 ? '+' : ''}${MoneyUtils.formatInvoice(netValue)} ج.م',
                    color: netValue < 0
                        ? VelocityColors.error
                        : const Color(0xFF166534),
                    bg: netValue < 0
                        ? const Color(0xFFFEE2E2)
                        : const Color(0xFFDCFCE7),
                  ),
                ],
              ),
            ),
          ),

          // ── Expanded detail ─────────────────────────────────────────
          if (_expanded)
            detailAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'خطأ في تحميل التفاصيل: $e',
                  style: TextStyle(color: VelocityColors.error),
                ),
              ),
              data: (items) => _buildDetail(items),
            ),
        ],
      ),
    );
  }

  Future<void> _printReport(List<_ItemView> items) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة في الإعدادات'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    setState(() => _printing = true);

    final s = widget.stocktake;
    final varItems = items.where((i) => i.hasVariance).toList();
    final net = items.fold(0, (sum, i) => sum + i.varianceValue);
    final locs = s.location.split(',');
    final locLabels = locs.map((l) {
      if (l == AppConstants.supermarketLocation) return 'supermarket';
      return 'stockroom';
    }).toList();

    final data = StocktakePrintData(
      storeName: settings.storeName,
      stocktakeId: s.id,
      locations: locLabels,
      scope: 'full',
      createdAt: s.createdAt,
      totalProductCount: items.length,
      varianceCount: varItems.length,
      totalVarianceValue: net,
      lines: varItems
          .map(
            (iv) => StocktakePrintLine(
              name: iv.product?.nameAr ?? '#${iv.item.productId}',
              location: iv.item.location ?? locs.first,
              isWeight: iv.isWeight,
              expectedUnits: iv.item.expectedQtyUnits,
              expectedGrams: iv.item.expectedQtyGrams,
              countedUnits: iv.item.countedQtyUnits,
              countedGrams: iv.item.countedQtyGrams,
              varianceValue: iv.varianceValue,
            ),
          )
          .toList(),
    );

    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printStocktakeAsImage(context, printerName, data);
    if (!mounted) return;
    setState(() => _printing = false);
    if (err != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red));
    }
  }

  Widget _buildDetail(List<_ItemView> items) {
    final varItems = items.where((i) => i.hasVariance).toList();
    final matchItems = items.where((i) => !i.hasVariance).toList();
    final shown = _showAll ? items : varItems;

    final shortage = varItems
        .where((i) => i.varianceValue < 0)
        .fold(0, (s, i) => s + i.varianceValue);
    final overage = varItems
        .where((i) => i.varianceValue > 0)
        .fold(0, (s, i) => s + i.varianceValue);
    final net = shortage + overage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: VelocityColors.outlineVariant),

        // ── Table header ──────────────────────────────────────────────
        Container(
          color: VelocityColors.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  'المنتج',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 52,
                child: Text(
                  'الموقع',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 90,
                child: Text(
                  'المتوقع',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 90,
                child: Text(
                  'المعدود',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 110,
                child: Text(
                  'الفرق (${MoneyUtils.formatInvoice(net)} ج.م)',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: net < 0
                        ? VelocityColors.error
                        : const Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: VelocityColors.outlineVariant),

        // ── Rows ─────────────────────────────────────────────────────
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: Text(
                'لا توجد فروقات — جميع الكميات مطابقة ✅',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF166534),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
        else
          ...shown.map((iv) => _ItemRow(iv: iv)),

        // ── Footer ───────────────────────────────────────────────────
        Divider(height: 1, color: VelocityColors.outlineVariant),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Row(
            children: [
              _StatPill(
                label: 'مطابق',
                value: '${matchItems.length}',
                color: const Color(0xFF166534),
                bg: const Color(0xFFDCFCE7),
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'بفروقات',
                value: '${varItems.length}',
                color: const Color(0xFFB45309),
                bg: VelocityColors.warningContainer,
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'عجز',
                value: '${MoneyUtils.formatInvoice(shortage)} ج.م',
                color: VelocityColors.error,
                bg: const Color(0xFFFEE2E2),
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'زيادة',
                value: '${MoneyUtils.formatInvoice(overage)} ج.م',
                color: const Color(0xFF166534),
                bg: const Color(0xFFDCFCE7),
              ),
              const Spacer(),
              // ── Print button ─────────────────────────────────────
              SizedBox(
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: _printing ? null : () => _printReport(items),
                  icon: _printing
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print_outlined, size: 15),
                  label: Text(
                    _printing ? 'جاري الطباعة...' : 'طباعة التقرير',
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (matchItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
            child: TextButton.icon(
              onPressed: () => setState(() => _showAll = !_showAll),
              icon: Icon(
                _showAll ? Icons.visibility_off : Icons.visibility,
                size: 14,
              ),
              label: Text(
                _showAll
                    ? 'إخفاء المطابقة (${matchItems.length})'
                    : 'عرض المطابقة أيضاً (${matchItems.length})',
                style: const TextStyle(fontSize: 12),
              ),
              style: TextButton.styleFrom(
                foregroundColor: VelocityColors.onSurfaceVariant,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          )
        else
          const SizedBox(height: 12),
      ],
    );
  }
}

// ─── Item row ──────────────────────────────────────────────────────────────

class _ItemRow extends StatelessWidget {
  final _ItemView iv;
  const _ItemRow({required this.iv});

  @override
  Widget build(BuildContext context) {
    final hasVar = iv.hasVariance;
    final varVal = iv.varianceValue;
    return Container(
      color: hasVar
          ? const Color(0xFFFFFBEB)
          : VelocityColors.surfaceContainerLowest,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  iv.product?.nameAr ?? '#${iv.item.productId}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (iv.product != null)
                  Text(
                    iv.product!.sku,
                    style: TextStyle(
                      fontSize: 10,
                      color: VelocityColors.onSurfaceVariant,
                      fontFamily: 'IBM Plex Mono',
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: 52,
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: iv.locationLabel == 'ماركت'
                    ? VelocityColors.surfaceContainerLow
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                iv.locationLabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: iv.locationLabel == 'ماركت'
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF166534),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              iv.expectedStr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              iv.countedStr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: hasVar ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hasVar ? iv.varianceStr : '✓',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: hasVar
                        ? (iv.varianceNum < 0
                              ? VelocityColors.error
                              : const Color(0xFF166534))
                        : const Color(0xFF166534),
                  ),
                ),
                if (hasVar && varVal != 0)
                  Text(
                    '${varVal >= 0 ? '+' : ''}${MoneyUtils.formatInvoice(varVal)} ج.م',
                    style: TextStyle(
                      fontSize: 10,
                      color: varVal < 0
                          ? VelocityColors.error
                          : const Color(0xFF166534),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helper widgets ────────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  const _Chip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: VelocityColors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
