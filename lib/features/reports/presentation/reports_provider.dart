import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class DailySale {
  final DateTime date;
  final int invoiceCount;
  final int total;
  final int cashTotal;
  final int cardTotal;

  const DailySale({
    required this.date,
    this.invoiceCount = 0,
    this.total = 0,
    this.cashTotal = 0,
    this.cardTotal = 0,
  });
}

class ProductSaleSummary {
  final int productId;
  final String productName;

  /// Stored product type: 'weight' or 'piece_*'. Drives whether the UI
  /// shows `qtyGrams` as kg or `qtySold` as قطعة.
  final String productType;
  final int qtySold;
  final int qtyGrams;
  final int totalRevenue;
  final int totalCost;
  final int profit;

  const ProductSaleSummary({
    required this.productId,
    required this.productName,
    this.productType = 'piece_gtin',
    this.qtySold = 0,
    this.qtyGrams = 0,
    this.totalRevenue = 0,
    this.totalCost = 0,
    this.profit = 0,
  });

  bool get isWeight => productType == 'weight';

  /// User-facing quantity string — kg for weight, قطعة for pieces.
  String get formattedQty => isWeight
      ? '${(qtyGrams / 1000).toStringAsFixed(3)} كجم'
      : '$qtySold قطعة';
}

class TopSellingProduct {
  final int productId;
  final String productName;
  final String productType;
  final int totalUnits;
  final int totalGrams;

  const TopSellingProduct({
    required this.productId,
    required this.productName,
    required this.productType,
    this.totalUnits = 0,
    this.totalGrams = 0,
  });

  String get formattedQty => productType == 'weight'
      ? '${(totalGrams / 1000).toStringAsFixed(3)} كجم'
      : '$totalUnits قطعة';
}

class ReturnEntry {
  final Return record;
  final List<ReturnItem> items;
  const ReturnEntry({required this.record, required this.items});
}

class ReportsState {
  final bool isLoading;
  final String? error;
  final List<DailySale> dailySales;
  final List<Invoice> invoices;
  final List<ProductSaleSummary> productSales;
  final List<Product> lowStockProducts;
  final List<Product> expiringProducts;
  final List<ReturnEntry> returns;
  final List<TopSellingProduct> topSelling;

  const ReportsState({
    this.isLoading = false,
    this.error,
    this.dailySales = const [],
    this.invoices = const [],
    this.productSales = const [],
    this.lowStockProducts = const [],
    this.expiringProducts = const [],
    this.returns = const [],
    this.topSelling = const [],
  });
}

class ReportsNotifier extends StateNotifier<ReportsState> {
  final AppDatabase _db;

  ReportsNotifier(this._db) : super(const ReportsState());

  Future<void> loadDailySales(DateTime month) async {
    state = const ReportsState(isLoading: true);
    try {
      final startOfMonth = DateTime(month.year, month.month, 1);
      final startOfNext = DateTime(month.year, month.month + 1, 1);

      final invoices =
          await (_db.select(_db.invoices)
                ..where(
                  (i) => i.createdAt.isBetweenValues(startOfMonth, startOfNext),
                )
                ..orderBy([
                  (i) => OrderingTerm(
                    expression: i.createdAt,
                    mode: OrderingMode.desc,
                  ),
                ]))
              .get();

      final invoiceIds = invoices.map((i) => i.id).toSet();
      final allPayments = await _db.select(_db.payments).get();
      final payments = allPayments
          .where((p) => invoiceIds.contains(p.invoiceId))
          .toList();

      final Map<String, DailySale> dayMap = {};
      for (final inv in invoices) {
        final key =
            '${inv.createdAt.year}-${inv.createdAt.month.toString().padLeft(2, '0')}-${inv.createdAt.day.toString().padLeft(2, '0')}';
        final invPayments = payments.where((p) => p.invoiceId == inv.id);
        final cashTotal = invPayments
            .where((p) => p.method == 'cash')
            .fold<int>(0, (s, p) => s + p.amount);
        final cardTotal = invPayments
            .where((p) => p.method == 'card')
            .fold<int>(0, (s, p) => s + p.amount);

        dayMap.update(
          key,
          (d) => DailySale(
            date: d.date,
            invoiceCount: d.invoiceCount + 1,
            total: d.total + inv.total,
            cashTotal: d.cashTotal + cashTotal,
            cardTotal: d.cardTotal + cardTotal,
          ),
          ifAbsent: () => DailySale(
            date: DateTime(
              inv.createdAt.year,
              inv.createdAt.month,
              inv.createdAt.day,
            ),
            invoiceCount: 1,
            total: inv.total,
            cashTotal: cashTotal,
            cardTotal: cardTotal,
          ),
        );
      }

      final sorted = dayMap.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      state = ReportsState(dailySales: sorted);
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل التقارير: $e');
    }
  }

  Future<void> loadInvoicesByDate(DateTime from, DateTime to) async {
    state = const ReportsState(isLoading: true);
    try {
      final invoices =
          await (_db.select(_db.invoices)
                ..where((i) => i.createdAt.isBetweenValues(from, to))
                ..orderBy([
                  (i) => OrderingTerm(
                    expression: i.createdAt,
                    mode: OrderingMode.desc,
                  ),
                ]))
              .get();
      state = ReportsState(invoices: invoices);
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل الفواتير: $e');
    }
  }

  Future<void> loadProductSales(DateTime from, DateTime to) async {
    state = const ReportsState(isLoading: true);
    try {
      final invoices = await (_db.select(
        _db.invoices,
      )..where((i) => i.createdAt.isBetweenValues(from, to))).get();

      if (invoices.isEmpty) {
        state = const ReportsState(productSales: []);
        return;
      }

      final invoiceIds = invoices.map((i) => i.id).toList();
      final lines = await (_db.select(
        _db.invoiceLines,
      )..where((l) => l.invoiceId.isIn(invoiceIds))).get();

      final products = await _db.select(_db.products).get();
      final productMap = {for (final p in products) p.id: p};

      final Map<int, ProductSaleSummary> summaryMap = {};
      for (final line in lines) {
        final product = productMap[line.productId];
        final isWeight = product?.type == 'weight';
        // For weight products: cost = costPerKg * (grams / 1000) — apply
        // integer division to stay in piastres without losing precision.
        final cost = isWeight
            ? (line.qtyGrams * (product?.costPrice ?? 0)) ~/ 1000
            : line.qtyUnits * (product?.costPrice ?? 0);
        summaryMap.update(
          line.productId,
          (s) => ProductSaleSummary(
            productId: s.productId,
            productName: s.productName,
            productType: s.productType,
            qtySold: s.qtySold + line.qtyUnits,
            qtyGrams: s.qtyGrams + line.qtyGrams,
            totalRevenue: s.totalRevenue + line.lineTotal,
            totalCost: s.totalCost + cost,
            profit: (s.totalRevenue + line.lineTotal) - (s.totalCost + cost),
          ),
          ifAbsent: () => ProductSaleSummary(
            productId: line.productId,
            productName: line.productName,
            productType: product?.type ?? 'piece_gtin',
            qtySold: line.qtyUnits,
            qtyGrams: line.qtyGrams,
            totalRevenue: line.lineTotal,
            totalCost: cost,
            profit: line.lineTotal - cost,
          ),
        );
      }

      final sorted = summaryMap.values.toList()
        ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

      state = ReportsState(productSales: sorted);
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل مبيعات المنتجات: $e');
    }
  }

  Future<void> loadTopSellingToday({int limit = 5}) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      final rows = await _db
          .customSelect(
            '''
        SELECT 
          p.id AS product_id,
          p.name_ar AS product_name,
          p.type AS product_type,
          COALESCE(SUM(il.qty_units), 0) AS total_units,
          COALESCE(SUM(il.qty_grams), 0) AS total_grams
        FROM invoice_lines il
        INNER JOIN invoices i ON il.invoice_id = i.id
        INNER JOIN products p ON il.product_id = p.id
        WHERE i.created_at >= ? AND i.created_at < ?
        GROUP BY p.id, p.name_ar, p.type
        ORDER BY SUM(il.qty_units) + SUM(il.qty_grams) DESC
        LIMIT ?
        ''',
            variables: [
              Variable.withString(todayStart.toIso8601String()),
              Variable.withString(todayEnd.toIso8601String()),
              Variable.withInt(limit),
            ],
            readsFrom: {_db.invoiceLines, _db.invoices, _db.products},
          )
          .get();

      state = ReportsState(
        topSelling: rows.map((row) {
          return TopSellingProduct(
            productId: row.read('product_id'),
            productName: row.read('product_name'),
            productType: row.read('product_type'),
            totalUnits: row.read('total_units'),
            totalGrams: row.read('total_grams'),
          );
        }).toList(),
      );
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل الأكثر مبيعاً: $e');
    }
  }

  Future<void> loadLowStock() async {
    state = const ReportsState(isLoading: true);
    try {
      final products = await _db.select(_db.products).get();
      final balances = await _db.select(_db.stockBalances).get();

      final lowStock = products.where((p) {
        if (p.lowStockThreshold == null) return false;
        final stockroom = balances
            .where(
              (b) =>
                  b.productId == p.id &&
                  b.location == AppConstants.stockroomLocation,
            )
            .fold<int>(0, (s, b) => s + b.quantityUnits);
        final supermarket = balances
            .where(
              (b) =>
                  b.productId == p.id &&
                  b.location == AppConstants.supermarketLocation,
            )
            .fold<int>(0, (s, b) => s + b.quantityUnits);
        return (stockroom + supermarket) <= p.lowStockThreshold!;
      }).toList();

      state = ReportsState(lowStockProducts: lowStock);
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل المخزون المنخفض: $e');
    }
  }

  Future<void> loadReturns({int limit = 100}) async {
    state = const ReportsState(isLoading: true);
    try {
      final returns =
          await (_db.select(_db.returns)
                ..orderBy([
                  (r) => OrderingTerm(
                    expression: r.createdAt,
                    mode: OrderingMode.desc,
                  ),
                ])
                ..limit(limit))
              .get();
      if (returns.isEmpty) {
        state = const ReportsState(returns: []);
        return;
      }
      final ids = returns.map((r) => r.id).toList();
      final allItems = await (_db.select(
        _db.returnItems,
      )..where((ri) => ri.returnId.isIn(ids))).get();
      final byReturnId = <int, List<ReturnItem>>{};
      for (final it in allItems) {
        byReturnId.putIfAbsent(it.returnId, () => []).add(it);
      }
      state = ReportsState(
        returns: returns
            .map(
              (r) =>
                  ReturnEntry(record: r, items: byReturnId[r.id] ?? const []),
            )
            .toList(),
      );
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل المرتجعات: $e');
    }
  }

  Future<void> loadExpiring({int days = 30}) async {
    state = const ReportsState(isLoading: true);
    try {
      final threshold = DateTime.now().add(Duration(days: days));
      final products =
          await (_db.select(_db.products)
                ..where(
                  (p) =>
                      p.expiryDate.isNotNull() &
                      p.expiryDate.isSmallerThanValue(threshold),
                )
                ..orderBy([
                  (p) => OrderingTerm(
                    expression: p.expiryDate,
                    mode: OrderingMode.asc,
                  ),
                ]))
              .get();
      state = ReportsState(expiringProducts: products);
    } catch (e) {
      state = ReportsState(error: 'فشل تحميل المنتجات المنتهية: $e');
    }
  }
}

final reportsProvider = StateNotifierProvider<ReportsNotifier, ReportsState>((
  ref,
) {
  return ReportsNotifier(ref.watch(databaseProvider));
});
