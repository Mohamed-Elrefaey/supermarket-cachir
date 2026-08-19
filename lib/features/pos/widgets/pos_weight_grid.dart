import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/pos_palette.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/store_logo_image.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/pos/dialogs/smart_scan_transfer_dialog.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';
import 'package:pos_supermarket/features/pos/widgets/weight_entry_sheet.dart';
import 'package:pos_supermarket/features/pos/widgets/weight_products_panel.dart'
    show weightProductsProvider, supermarketBalancesProvider;

/// Products without an external barcode (internal-code piece products).
final otherProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.products)..where(
        (p) => p.type.equals('piece_internal') & p.isActive.equals(true),
      ))
      .watch();
});

enum _Category { weight, other }

/// Permanent "المنتجات" panel on the POS screen with two categories:
/// منتجات بالوزن (weight) and منتجات أخرى (no-barcode piece products).
/// Reuses existing entry flows — no logic changes.
class PosWeightGrid extends ConsumerStatefulWidget {
  /// Called when a piece (no-barcode) product is tapped. The screen wires
  /// this to its existing `_addToCart` decision tree.
  final void Function(Product product) onPieceTap;

  /// View toggles (owned/persisted by the POS screen).
  final bool showWeight;
  final bool showOther;
  final ValueChanged<bool> onToggleWeight;
  final ValueChanged<bool> onToggleOther;

  /// Collapses the whole products panel (invoice takes the full width).
  final VoidCallback onCollapse;

  const PosWeightGrid({
    super.key,
    required this.onPieceTap,
    this.showWeight = true,
    this.showOther = true,
    required this.onToggleWeight,
    required this.onToggleOther,
    required this.onCollapse,
  });

  @override
  ConsumerState<PosWeightGrid> createState() => _PosWeightGridState();
}

class _PosWeightGridState extends ConsumerState<PosWeightGrid> {
  _Category _category = _Category.weight;
  String _query = '';
  String? _categoryFilter; // null = الكل
  late PosPalette _palette;

  /// Keeps the active category valid when one is hidden.
  _Category get _effectiveCategory {
    if (_category == _Category.weight && !widget.showWeight) {
      return _Category.other;
    }
    if (_category == _Category.other && !widget.showOther) {
      return _Category.weight;
    }
    return _category;
  }

  @override
  Widget build(BuildContext context) {
    _palette = PosPalette.of(ref);
    return Container(
      decoration: BoxDecoration(
        color: _palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _palette.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Faint logo watermark behind the products.
            Positioned.fill(
              child: Center(
                child: const Opacity(
                  opacity: 0.06,
                  child: StoreLogoImage(width: 560),
                ),
              ),
            ),
            Column(
              children: [
                _header(),
                Divider(height: 1, color: _palette.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    style: TextStyle(color: _palette.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'بحث عن منتج...',
                      hintStyle: TextStyle(color: _palette.textMuted),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 20,
                        color: _palette.textSecondary,
                      ),
                      isDense: true,
                      filled: true,
                      fillColor: _palette.scaffoldBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _palette.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _palette.border),
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                  ),
                ),
                _categoryFilterRow(),
                Expanded(
                  child: (!widget.showWeight && !widget.showOther)
                      ? Center(
                          child: Text(
                            'كل الفئات مخفية — فعّلها من زر العرض بالأعلى',
                            style: TextStyle(color: _palette.textMuted),
                          ),
                        )
                      : _effectiveCategory == _Category.weight
                      ? _weightGrid()
                      : _otherGrid(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 22,
                color: _palette.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'المنتجات',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _palette.textPrimary,
                ),
              ),
              const Spacer(),
              // Show/hide categories menu.
              PopupMenuButton<String>(
                tooltip: 'إظهار/إخفاء الفئات',
                icon: Icon(
                  Icons.visibility_outlined,
                  color: _palette.textSecondary,
                ),
                onSelected: (v) {
                  if (v == 'weight') widget.onToggleWeight(!widget.showWeight);
                  if (v == 'other') widget.onToggleOther(!widget.showOther);
                },
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: 'weight',
                    checked: widget.showWeight,
                    child: const Text('منتجات بالوزن'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'other',
                    checked: widget.showOther,
                    child: const Text('منتجات أخرى'),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'إخفاء قسم المنتجات',
                onPressed: widget.onCollapse,
                icon: Icon(Icons.chevron_right, color: _palette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (widget.showWeight)
                _CategoryChip(
                  label: 'منتجات بالوزن',
                  icon: Icons.scale_outlined,
                  active: _effectiveCategory == _Category.weight,
                  palette: _palette,
                  onTap: () => setState(() {
                    _category = _Category.weight;
                    _categoryFilter = null;
                  }),
                ),
              if (widget.showWeight && widget.showOther)
                const SizedBox(width: 8),
              if (widget.showOther)
                _CategoryChip(
                  label: 'منتجات أخرى',
                  icon: Icons.category_outlined,
                  active: _effectiveCategory == _Category.other,
                  palette: _palette,
                  onTap: () => setState(() {
                    _category = _Category.other;
                    _categoryFilter = null;
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Weight category ─────────────────────────────────────────────────────────

  Widget _weightGrid() {
    final productsAsync = ref.watch(weightProductsProvider);
    final balancesAsync = ref.watch(supermarketBalancesProvider);
    final cart = ref.watch(posProvider).items;

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (products) => balancesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (balances) {
          final cartGrams = <int, int>{};
          for (final it in cart) {
            cartGrams[it.product.id] =
                (cartGrams[it.product.id] ?? 0) + it.qtyGrams;
          }
          int availFor(Product p) {
            if (!p.tracksInventory) return 999999; // always available
            final sm = balances[p.id]?.quantityGrams ?? 0;
            return (sm - (cartGrams[p.id] ?? 0)).clamp(0, sm);
          }

          final list = _filterSort(products, availFor);
          if (list.isEmpty) return _emptyOrNoMatch(products.isEmpty, 'وزنية');

          return _gridView(list.length, (i) {
            final p = list[i];
            final avail = availFor(p);
            return _ProductGridCard(
              name: p.nameAr,
              price: p.sellPrice,
              unitLabel: 'ج / كيلو',
              isOut: avail <= 0,
              palette: _palette,
              onTap: () => _onWeightTap(p, avail, balances[p.id]),
            );
          });
        },
      ),
    );
  }

  // ── Other (no-barcode) category ─────────────────────────────────────────────

  Widget _otherGrid() {
    final productsAsync = ref.watch(otherProductsProvider);
    final balancesAsync = ref.watch(supermarketBalancesProvider);
    final cart = ref.watch(posProvider).items;

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ: $e')),
      data: (products) => balancesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (balances) {
          final cartUnits = <int, int>{};
          for (final it in cart) {
            cartUnits[it.product.id] =
                (cartUnits[it.product.id] ?? 0) + it.qtyUnits;
          }
          int availFor(Product p) {
            final sm = balances[p.id]?.quantityUnits ?? 0;
            return (sm - (cartUnits[p.id] ?? 0)).clamp(0, sm);
          }

          final list = _filterSort(products, availFor);
          if (list.isEmpty) {
            return _emptyOrNoMatch(products.isEmpty, 'بدون باركود');
          }

          return _gridView(list.length, (i) {
            final p = list[i];
            final avail = availFor(p);
            return _ProductGridCard(
              name: p.nameAr,
              price: p.sellPrice,
              unitLabel: 'ج / قطعة',
              isOut: avail <= 0,
              palette: _palette,
              onTap: () => widget.onPieceTap(p),
            );
          });
        },
      ),
    );
  }

  // ── Category filter row ─────────────────────────────────────────────────────

  Widget _categoryFilterRow() {
    final async = _category == _Category.weight
        ? ref.watch(weightProductsProvider)
        : ref.watch(otherProductsProvider);
    final products = async.maybeWhen(
      data: (p) => p,
      orElse: () => const <Product>[],
    );
    final cats = <String>{};
    for (final p in products) {
      final c = p.category?.trim();
      if (c != null && c.isNotEmpty) cats.add(c);
    }
    if (cats.isEmpty) return const SizedBox.shrink();
    final list = cats.toList()..sort();

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _FilterChip(
            label: 'الكل',
            active: _categoryFilter == null,
            palette: _palette,
            onTap: () => setState(() => _categoryFilter = null),
          ),
          for (final c in list) ...[
            const SizedBox(width: 8),
            _FilterChip(
              label: c,
              active: _categoryFilter == c,
              palette: _palette,
              onTap: () => setState(() => _categoryFilter = c),
            ),
          ],
        ],
      ),
    );
  }

  // ── Shared helpers ──────────────────────────────────────────────────────────

  List<Product> _filterSort(
    List<Product> products,
    int Function(Product) availFor,
  ) {
    var filtered = _query.isEmpty
        ? products
        : products.where((p) {
            return p.nameAr.toLowerCase().contains(_query) ||
                p.sku.toLowerCase().contains(_query) ||
                (p.nameEn ?? '').toLowerCase().contains(_query);
          }).toList();
    if (_categoryFilter != null) {
      filtered = filtered
          .where((p) => (p.category?.trim() ?? '') == _categoryFilter)
          .toList();
    }
    return [...filtered]..sort((a, b) {
      final ao = availFor(a) == 0 ? 1 : 0;
      final bo = availFor(b) == 0 ? 1 : 0;
      if (ao != bo) return ao - bo;
      return a.nameAr.compareTo(b.nameAr);
    });
  }

  Widget _gridView(int count, Widget Function(int) builder) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 720 ? 4 : (c.maxWidth >= 480 ? 3 : 2);
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            // Short, fixed-height cards — just enough for the name + price row.
            mainAxisExtent: 92,
          ),
          itemCount: count,
          itemBuilder: (_, i) => builder(i),
        );
      },
    );
  }

  Widget _emptyOrNoMatch(bool empty, String kind) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: _palette.borderStrong,
            ),
            const SizedBox(height: 12),
            Text(
              empty ? 'لا توجد منتجات $kind' : 'لا توجد منتجات مطابقة',
              style: TextStyle(color: _palette.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onWeightTap(
    Product product,
    int availableGrams,
    StockBalance? smBal,
  ) async {
    // Untracked weight products: open entry sheet immediately, no stock checks.
    if (!product.tracksInventory) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => WeightEntrySheet(product: product, availableGrams: 0),
      );
      return;
    }
    final exp = product.expiryDate;
    if (exp != null && exp.isBefore(DateTime.now())) {
      await showExpiredProductDialog(context, product.nameAr);
      return;
    }
    if (availableGrams > 0) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) =>
            WeightEntrySheet(product: product, availableGrams: availableGrams),
      );
      return;
    }
    final srBal = await ref
        .read(stockDaoProvider)
        .getBalance(product.id, AppConstants.stockroomLocation);
    if (!mounted) return;
    final srGrams = srBal?.quantityGrams ?? 0;
    final cartGrams = ref
        .read(posProvider)
        .items
        .where((i) => i.product.id == product.id)
        .fold<int>(0, (s, i) => s + i.qtyGrams);

    if (srGrams > 0) {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => SmartScanTransferDialog(
          product: product,
          supermarketUnits: smBal?.quantityUnits ?? 0,
          supermarketGrams: smBal?.quantityGrams ?? 0,
          cartUnits: 0,
          cartGrams: cartGrams,
          stockroomUnits: srBal?.quantityUnits ?? 0,
          stockroomGrams: srGrams,
          reason: (smBal?.quantityGrams ?? 0) > 0
              ? SmartScanReason.exhaustedByCart
              : SmartScanReason.notInSupermarket,
        ),
      );
      return;
    }
    await showFullyExhaustedDialog(
      context,
      productName: product.nameAr,
      supermarketBalance: smBal?.quantityGrams ?? 0,
      cartQty: cartGrams,
      stockroomBalance: srGrams,
      isWeight: true,
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final PosPalette palette;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? palette.primary : palette.scaffoldBg,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: active ? palette.primary : palette.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? palette.onPrimary : palette.textSecondary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final PosPalette palette;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? palette.primary : palette.scaffoldBg,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: active ? palette.primary : palette.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? palette.onPrimary : palette.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: active ? palette.onPrimary : palette.textSecondary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final String name;
  final int price;
  final String unitLabel;
  final bool isOut;
  final PosPalette palette;
  final VoidCallback onTap;
  const _ProductGridCard({
    required this.name,
    required this.price,
    required this.unitLabel,
    required this.isOut,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isOut ? palette.scaffoldBg : palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isOut ? palette.danger : palette.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              // Price next to the unit label on one line.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${MoneyUtils.formatInvoice(price)} ج.م',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    unitLabel,
                    style: TextStyle(fontSize: 11, color: palette.textMuted),
                  ),
                ],
              ),
              if (isOut)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'نفد',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: palette.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
