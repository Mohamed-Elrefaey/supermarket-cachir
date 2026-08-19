import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/pos/dialogs/smart_scan_transfer_dialog.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';
import 'package:pos_supermarket/features/pos/widgets/weight_entry_sheet.dart';
import 'package:pos_supermarket/features/pos/widgets/weight_product_card.dart';

/// Side-panel (right-aligned overlay) listing all weight products with
/// real-time supermarket-balance availability (net of cart). Tapping a
/// row opens the weight entry sheet; an out-of-stock row triggers the
/// existing smart-scan transfer dialog so the cashier can pull stock
/// from the warehouse.
class WeightProductsPanel extends ConsumerStatefulWidget {
  const WeightProductsPanel({super.key});

  @override
  ConsumerState<WeightProductsPanel> createState() =>
      _WeightProductsPanelState();
}

class _WeightProductsPanelState extends ConsumerState<WeightProductsPanel> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(weightProductsProvider);
    final balancesAsync = ref.watch(supermarketBalancesProvider);
    final cartItems = ref.watch(posProvider).items;

    final size = MediaQuery.of(context).size;
    final panelWidth = size.width < 600
        ? size.width
        : (size.width * 0.42).clamp(420, 560);

    return SafeArea(
      child: Align(
        alignment: Directionality.of(context) == TextDirection.rtl
            ? Alignment.centerLeft
            : Alignment.centerRight,
        child: Material(
          color: VelocityColors.surface,
          elevation: 6,
          child: SizedBox(
            width: panelWidth.toDouble(),
            height: size.height,
            child: Column(
              children: [
                _header(context),
                _searchBar(),
                const Divider(height: 1),
                Expanded(
                  child: productsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('خطأ: $e')),
                    data: (products) => balancesAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('خطأ: $e')),
                      data: (balancesMap) =>
                          _buildList(products, balancesMap, cartItems),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      color: VelocityColors.primaryContainer,
      child: Row(
        children: [
          const Icon(Icons.scale_outlined, color: VelocityColors.onPrimary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'منتجات الوزن',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: VelocityColors.onPrimary,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close, color: VelocityColors.onPrimary),
            tooltip: 'إغلاق',
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'بحث عن منتج وزني...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: VelocityColors.surfaceContainerLowest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: VelocityColors.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: VelocityColors.outlineVariant),
          ),
          isDense: true,
        ),
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
      ),
    );
  }

  Widget _buildList(
    List<Product> products,
    Map<int, StockBalance> balancesMap,
    List<CartItem> cartItems,
  ) {
    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.scale_outlined,
                size: 64,
                color: VelocityColors.onSurfaceVariant,
              ),
              SizedBox(height: 12),
              Text(
                'لا توجد منتجات وزنية',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              SizedBox(height: 6),
              Text(
                'أضف منتجات من نوع "وزني" من شاشة المنتجات',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Filter by search
    final filtered = _query.isEmpty
        ? products
        : products.where((p) {
            return p.nameAr.toLowerCase().contains(_query) ||
                p.sku.toLowerCase().contains(_query) ||
                (p.nameEn ?? '').toLowerCase().contains(_query);
          }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          'لا توجد منتجات وزنية مطابقة',
          style: TextStyle(
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      );
    }

    // Compute (productId → cart grams) and (productId → available grams)
    final cartByProductId = <int, int>{};
    for (final it in cartItems) {
      cartByProductId[it.product.id] =
          (cartByProductId[it.product.id] ?? 0) + it.qtyGrams;
    }

    int availableFor(Product p) {
      if (!p.tracksInventory) return -1; // sentinel: always available
      final bal = balancesMap[p.id];
      final smGrams = bal?.quantityGrams ?? 0;
      final inCart = cartByProductId[p.id] ?? 0;
      return (smGrams - inCart).clamp(0, smGrams);
    }

    // Sort: untracked + in-stock alphabetically first, then out-of-stock.
    final sorted = [...filtered]
      ..sort((a, b) {
        final aOut = availableFor(a) == 0
            ? 1
            : 0; // -1 sentinel > 0, so untracked = 0
        final bOut = availableFor(b) == 0 ? 1 : 0;
        if (aOut != bOut) return aOut - bOut;
        return a.nameAr.compareTo(b.nameAr);
      });

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      itemCount: sorted.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = sorted[i];
        // availableFor returns -1 sentinel for untracked; pass 0 to card UI
        // so it shows "بدون تتبع مخزون" rather than a quantity.
        final avail = availableFor(p);
        return WeightProductCard(
          product: p,
          availableGrams: avail < 0 ? 0 : avail,
          onTap: () => _onTap(p, avail, balancesMap[p.id]),
        );
      },
    );
  }

  Future<void> _onTap(
    Product product,
    int availableGrams,
    StockBalance? smBal,
  ) async {
    // Expiry guard (tracked products only — untracked have no stored stock).
    if (product.tracksInventory) {
      final exp = product.expiryDate;
      if (exp != null && exp.isBefore(DateTime.now())) {
        await showExpiredProductDialog(context, product.nameAr);
        return;
      }
    }

    // Untracked: open the weight-entry sheet immediately, no stock checks.
    if (!product.tracksInventory) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => WeightEntrySheet(
          product: product,
          availableGrams: 0, // ignored by sheet for untracked
        ),
      );
      return;
    }

    // Tracked — normal availability flow.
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

    // Supermarket exhausted (after cart). Check stockroom.
    final stockDao = ref.read(stockDaoProvider);
    final srBal = await stockDao.getBalance(
      product.id,
      AppConstants.stockroomLocation,
    );
    if (!mounted) return;
    final srGrams = srBal?.quantityGrams ?? 0;

    if (srGrams > 0) {
      // Compute cart grams for this product to pass into the dialog
      final cartItems = ref.read(posProvider).items;
      final cartGrams = cartItems
          .where((i) => i.product.id == product.id)
          .fold<int>(0, (s, i) => s + i.qtyGrams);
      final hadSm = (smBal?.quantityGrams ?? 0) > 0;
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
          reason: hadSm
              ? SmartScanReason.exhaustedByCart
              : SmartScanReason.notInSupermarket,
        ),
      );
      return;
    }

    // Fully exhausted
    await showFullyExhaustedDialog(
      context,
      productName: product.nameAr,
      supermarketBalance: smBal?.quantityGrams ?? 0,
      cartQty: (ref
          .read(posProvider)
          .items
          .where((i) => i.product.id == product.id)
          .fold<int>(0, (s, i) => s + i.qtyGrams)),
      stockroomBalance: srGrams,
      isWeight: true,
    );
  }
}

// ─── Providers (kept local to the panel) ────────────────────────────────────

final weightProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.products,
  )..where((p) => p.type.equals('weight') & p.isActive.equals(true))).watch();
});

final supermarketBalancesProvider =
    StreamProvider.autoDispose<Map<int, StockBalance>>((ref) {
      final db = ref.watch(databaseProvider);
      return (db.select(db.stockBalances)
            ..where((b) => b.location.equals(AppConstants.supermarketLocation)))
          .watch()
          .map((rows) => {for (final r in rows) r.productId: r});
    });
