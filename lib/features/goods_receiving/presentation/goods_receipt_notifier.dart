import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/movement_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class GoodsReceiptState {
  final List<GoodsReceipt> receipts;
  final bool isLoading;
  final String? error;

  const GoodsReceiptState({
    this.receipts = const [],
    this.isLoading = false,
    this.error,
  });
}

class ReceiptLineItem {
  final int productId;
  final String productName;
  final int qtyUnits;

  /// Destination stock location for this line — either
  /// [AppConstants.supermarketLocation] (الماركت) or
  /// [AppConstants.stockroomLocation] (المخزن). Chosen per product.
  final String location;

  /// Optional expiry date for this received quantity. When set, a matching
  /// expiry batch (دفعة) is recorded so it appears in the "قارب الانتهاء" tab.
  final DateTime? expiryDate;

  const ReceiptLineItem({
    required this.productId,
    required this.productName,
    this.qtyUnits = 0,
    this.location = AppConstants.stockroomLocation,
    this.expiryDate,
  });
}

class GoodsReceiptNotifier extends StateNotifier<GoodsReceiptState> {
  final AppDatabase _db;
  final StockDao _stockDao;
  final MovementDao _movementDao;

  GoodsReceiptNotifier(this._db)
    : _stockDao = StockDao(_db),
      _movementDao = MovementDao(_db),
      super(const GoodsReceiptState()) {
    load();
  }

  Future<void> load() async {
    state = const GoodsReceiptState(isLoading: true);
    try {
      final receipts =
          await (_db.select(_db.goodsReceipts)..orderBy([
                (r) => OrderingTerm(
                  expression: r.createdAt,
                  mode: OrderingMode.desc,
                ),
              ]))
              .get();
      state = GoodsReceiptState(receipts: receipts);
    } catch (e) {
      state = GoodsReceiptState(error: 'فشل تحميل الإيصالات: $e');
    }
  }

  Future<Product?> findProductByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    return (_db.select(
      _db.products,
    )..where((p) => p.sku.equals(trimmed))).getSingleOrNull();
  }

  /// Partial-match suggestions for the goods-receipt code field.
  /// Matches the query against SKU or Arabic name. Returns up to [limit]
  /// active products, sorted with exact-SKU first.
  Future<List<Product>> searchProducts(String query, {int limit = 6}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final rows =
        await (_db.select(_db.products)
              ..where(
                (p) =>
                    (p.sku.contains(trimmed) | p.nameAr.contains(trimmed)) &
                    p.isActive.equals(true) &
                    // Untracked weight products have no stock to receive.
                    (p.type.equals('weight').not() |
                        p.tracksInventory.equals(true)),
              )
              ..limit(limit))
            .get();
    // Exact SKU match first (if any), then the rest in DB order.
    rows.sort((a, b) {
      final ax = a.sku == trimmed ? 0 : 1;
      final bx = b.sku == trimmed ? 0 : 1;
      return ax.compareTo(bx);
    });
    return rows;
  }

  Future<int> createProduct(
    String name,
    String sku, {
    int sellPrice = 0,
  }) async {
    final id = await _db
        .into(_db.products)
        .insert(
          ProductsCompanion.insert(
            sku: sku,
            nameAr: name,
            type: 'piece_gtin',
            costPrice: 0,
            sellPrice: sellPrice,
          ),
        );
    return id;
  }

  Future<String?> createReceipt({
    required int totalCost,
    required bool fromDrawer,
    required int userId,
    required List<ReceiptLineItem> items,
  }) async {
    if (items.isEmpty) return 'يجب إضافة منتج واحد على الأقل';

    try {
      await _db.transaction(() async {
        final receiptId = await _db
            .into(_db.goodsReceipts)
            .insert(
              GoodsReceiptsCompanion.insert(
                totalCost: Value(totalCost),
                fromDrawer: Value(fromDrawer),
                createdBy: userId,
              ),
            );

        for (final item in items) {
          await _db
              .into(_db.goodsReceiptItems)
              .insert(
                GoodsReceiptItemsCompanion.insert(
                  receiptId: receiptId,
                  productId: item.productId,
                  qtyUnits: Value(item.qtyUnits),
                  unitCost: 0,
                ),
              );

          await _stockDao.upsertBalance(
            item.productId,
            item.location,
            unitsDelta: item.qtyUnits,
          );

          await _movementDao.insert(
            StockMovementsCompanion.insert(
              productId: item.productId,
              location: item.location,
              type: StockMovementType.receiving.name,
              qtyUnits: Value(item.qtyUnits),
              createdBy: userId,
            ),
          );

          // Record an expiry batch for this received quantity when a date was
          // given, so the stock shows in the "قارب الانتهاء" tab.
          if (item.expiryDate != null && item.qtyUnits > 0) {
            await _db
                .into(_db.productBatches)
                .insert(
                  ProductBatchesCompanion.insert(
                    productId: item.productId,
                    expiryDate: item.expiryDate!,
                    quantityUnits: Value(item.qtyUnits),
                  ),
                );
          }
        }
      });

      await load();
      return null;
    } catch (e) {
      return 'فشل إنشاء الإذن: $e';
    }
  }

  Future<int> getDrawerReceiptsTotal(DateTime from, DateTime to) async {
    final receipts =
        await (_db.select(_db.goodsReceipts)..where(
              (r) =>
                  r.fromDrawer.equals(true) &
                  r.createdAt.isBetweenValues(from, to),
            ))
            .get();
    return receipts.fold<int>(0, (sum, r) => sum + r.totalCost);
  }

  Future<List<GoodsReceiptItem>> getItems(int receiptId) async {
    return (_db.select(
      _db.goodsReceiptItems,
    )..where((i) => i.receiptId.equals(receiptId))).get();
  }
}

final goodsReceiptProvider =
    StateNotifierProvider<GoodsReceiptNotifier, GoodsReceiptState>((ref) {
      return GoodsReceiptNotifier(ref.watch(databaseProvider));
    });
