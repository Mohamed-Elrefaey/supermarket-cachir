import 'dart:async';

import 'package:drift/drift.dart'
    show BooleanExpressionOperators, ComparableExpr, Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

// ─── Enums ───────────────────────────────────────────────────────────────────

enum StockStatus { available, low, outOfStock }

enum ExpiryStatus { ok, nearExpiry, veryNearExpiry, expired }

enum InventoryFilter { all, low, outOfStock, nearExpiry }

enum SortMode { name, qtyAsc, qtyDesc, stockValue, expiry }

// ─── View Model ──────────────────────────────────────────────────────────────

class ProductWithBalance {
  final Product product;
  final StockBalance? balance;

  const ProductWithBalance({required this.product, this.balance});

  int get quantityUnits => balance?.quantityUnits ?? 0;
  int get quantityGrams => balance?.quantityGrams ?? 0;
  bool get isWeight => product.type == 'weight';

  StockStatus get stockStatus {
    if (!product.tracksInventory) return StockStatus.available;
    if (isWeight) {
      // Weight thresholds are in grams — no universal default makes sense, so
      // low detection only applies when a threshold was explicitly set.
      final threshold = product.lowStockThreshold ?? 0;
      if (quantityGrams == 0) return StockStatus.outOfStock;
      if (threshold > 0 && quantityGrams <= threshold) return StockStatus.low;
    } else {
      // Piece products fall back to the default threshold (10) when none is
      // set, so imported/legacy products still surface in the "منخفض" filter.
      final threshold =
          product.lowStockThreshold ?? AppConstants.defaultLowStockThreshold;
      if (quantityUnits == 0) return StockStatus.outOfStock;
      if (quantityUnits <= threshold) return StockStatus.low;
    }
    return StockStatus.available;
  }

  ExpiryStatus get expiryStatus {
    final expiry = product.expiryDate;
    if (expiry == null) return ExpiryStatus.ok;
    final diff = expiry.difference(DateTime.now()).inDays;
    if (diff < 0) return ExpiryStatus.expired;
    if (diff <= AppConstants.expiryRedDays) return ExpiryStatus.veryNearExpiry;
    if (diff <= AppConstants.expiryYellowDays) return ExpiryStatus.nearExpiry;
    return ExpiryStatus.ok;
  }

  double get stockFillRatio {
    final threshold =
        product.lowStockThreshold ??
        (isWeight ? 0 : AppConstants.defaultLowStockThreshold);
    if (threshold <= 0) return 1.0;
    final qty = isWeight ? quantityGrams : quantityUnits;
    return (qty / threshold).clamp(0.0, 1.0);
  }

  int get stockValue {
    if (isWeight) return (quantityGrams * product.costPrice) ~/ 1000;
    return quantityUnits * product.costPrice;
  }

  String get displayQty {
    if (isWeight) {
      if (!product.tracksInventory) return 'غير متتبع';
      return '${(quantityGrams / 1000).toStringAsFixed(3)} كجم';
    }
    return '$quantityUnits قطعة';
  }
}

// ─── Providers ───────────────────────────────────────────────────────────────

/// Increment to trigger a re-fetch of both location panels.
final inventoryRefreshProvider = StateProvider<int>((_) => 0);

/// Global sort applied to both panels simultaneously.
final globalSortProvider = StateProvider<SortMode>((_) => SortMode.name);

/// Barcode scan query — when set, both panels filter to show only the product
/// matching this barcode. Cleared by the user or when scan is dismissed.
final inventoryBarcodeSearchProvider = StateProvider<String>((_) => '');

/// All active products with the StockBalance for [location] (or null balance).
/// Reactively watches both tables — UI updates automatically on any insert,
/// update, or delete in products or stock_balances.
final locationInventoryRawProvider =
    StreamProvider.family<List<ProductWithBalance>, String>((ref, location) {
      final db = ref.watch(databaseProvider);

      final controller = StreamController<List<ProductWithBalance>>();

      Future<void> emit() async {
        try {
          final products = await db.select(db.products).get();
          final balances = await (db.select(
            db.stockBalances,
          )..where((s) => s.location.equals(location))).get();
          final balanceMap = <int, StockBalance>{
            for (final b in balances) b.productId: b,
          };
          if (!controller.isClosed) {
            controller.add(
              products
                  .where((p) => p.isActive)
                  .map(
                    (p) => ProductWithBalance(
                      product: p,
                      balance: balanceMap[p.id],
                    ),
                  )
                  .toList(),
            );
          }
        } catch (e) {
          if (!controller.isClosed) controller.addError(e);
        }
      }

      final productsSub = db.select(db.products).watch().listen((_) => emit());
      final balancesSub =
          (db.select(db.stockBalances)
                ..where((s) => s.location.equals(location)))
              .watch()
              .listen((_) => emit());

      ref.onDispose(() {
        productsSub.cancel();
        balancesSub.cancel();
        controller.close();
      });

      emit();
      return controller.stream;
    });

/// Total units sold per product across all sale movements at the supermarket
/// location. Computed once per [inventoryRefreshProvider] cycle.
///
/// Returned map: productId → (unitsSold, gramsSold). Products with no sales
/// are absent.
final productSalesCountProvider =
    FutureProvider<Map<int, ({int units, int grams})>>((ref) async {
      ref.watch(inventoryRefreshProvider);
      final db = ref.watch(databaseProvider);

      // Aggregate in SQL (GROUP BY product) instead of pulling every sale movement
      // into memory — keeps the inventory screen fast with years of data.
      // Sale movements are stored NEGATIVE; flip to positive.
      final rows = await db
          .customSelect(
            '''
    SELECT product_id AS pid,
           COALESCE(SUM(-qty_units), 0) AS units,
           COALESCE(SUM(-qty_grams), 0) AS grams
    FROM stock_movements
    WHERE location = ? AND type = ?
    GROUP BY product_id
    ''',
            variables: [
              Variable.withString(AppConstants.supermarketLocation),
              Variable.withString(StockMovementType.sale.name),
            ],
            readsFrom: {db.stockMovements},
          )
          .get();

      return {
        for (final r in rows)
          r.read<int>('pid'): (
            units: r.read<int>('units'),
            grams: r.read<int>('grams'),
          ),
      };
    });

/// Product ids that are "near expiry" — they have an expiry batch (دفعة) due
/// within 30 days (or already expired), OR a product-level expiry date in that
/// window. Reactive: re-emits when batches or products change. Used by the
/// board's "قارب الانتهاء" filter so it reflects batch expiry, not just the
/// single product-level date.
final nearExpiryProductIdsProvider = StreamProvider<Set<int>>((ref) {
  final db = ref.watch(databaseProvider);
  final controller = StreamController<Set<int>>();

  Future<void> emit() async {
    try {
      final threshold = TimeUtils.egyptNow().add(const Duration(days: 30));
      final ids = <int>{};
      final batches =
          await (db.select(db.productBatches)..where(
                (b) =>
                    b.expiryDate.isSmallerOrEqualValue(threshold) &
                    (b.quantityUnits.isBiggerThanValue(0) |
                        b.quantityGrams.isBiggerThanValue(0)),
              ))
              .get();
      for (final b in batches) {
        ids.add(b.productId);
      }
      final prods =
          await (db.select(db.products)..where(
                (p) =>
                    p.expiryDate.isNotNull() &
                    p.expiryDate.isSmallerOrEqualValue(threshold),
              ))
              .get();
      for (final p in prods) {
        ids.add(p.id);
      }
      if (!controller.isClosed) controller.add(ids);
    } catch (e) {
      if (!controller.isClosed) controller.addError(e);
    }
  }

  final s1 = db.select(db.productBatches).watch().listen((_) => emit());
  final s2 = db.select(db.products).watch().listen((_) => emit());
  ref.onDispose(() {
    s1.cancel();
    s2.cancel();
    controller.close();
  });
  emit();
  return controller.stream;
});

// ─── Filter / sort helpers ────────────────────────────────────────────────────

List<ProductWithBalance> filterAndSort(
  List<ProductWithBalance> raw, {
  required String query,
  String barcodeQuery = '',
  required InventoryFilter filter,
  required SortMode sort,
  Set<int> nearExpiryIds = const {},
}) {
  var list = raw.where((i) {
    if (barcodeQuery.isNotEmpty) {
      if (i.product.sku != barcodeQuery) return false;
    }
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      final nameAr = i.product.nameAr.toLowerCase();
      final nameEn = (i.product.nameEn ?? '').toLowerCase();
      final sku = i.product.sku.toLowerCase();
      if (!nameAr.contains(q) && !nameEn.contains(q) && !sku.contains(q)) {
        return false;
      }
    }
    return switch (filter) {
      InventoryFilter.all => true,
      InventoryFilter.low => i.stockStatus == StockStatus.low,
      InventoryFilter.outOfStock => i.stockStatus == StockStatus.outOfStock,
      // Near-expiry: product-level date OR a batch (دفعة) is near/expired, and
      // there's stock in THIS location to act on.
      InventoryFilter.nearExpiry =>
        (i.expiryStatus != ExpiryStatus.ok ||
                nearExpiryIds.contains(i.product.id)) &&
            (i.quantityUnits > 0 || i.quantityGrams > 0),
    };
  }).toList();

  list.sort(
    (a, b) => switch (sort) {
      SortMode.name => a.product.nameAr.compareTo(b.product.nameAr),
      SortMode.qtyAsc => _numericQty(a).compareTo(_numericQty(b)),
      SortMode.qtyDesc => _numericQty(b).compareTo(_numericQty(a)),
      SortMode.stockValue => b.stockValue.compareTo(a.stockValue),
      SortMode.expiry => _expirySort(a, b),
    },
  );

  return list;
}

int _numericQty(ProductWithBalance pwb) =>
    pwb.isWeight ? pwb.quantityGrams : pwb.quantityUnits;

int _expirySort(ProductWithBalance a, ProductWithBalance b) {
  final ae = a.product.expiryDate;
  final be = b.product.expiryDate;
  if (ae == null && be == null) return 0;
  if (ae == null) return 1;
  if (be == null) return -1;
  return ae.compareTo(be);
}
