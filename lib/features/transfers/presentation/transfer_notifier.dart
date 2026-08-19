import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/movement_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class TransferState {
  final List<Transfer> transfers;
  final bool isLoading;
  final String? error;

  const TransferState({
    this.transfers = const [],
    this.isLoading = false,
    this.error,
  });
}

class TransferLineItem {
  final int productId;
  final String productName;
  final int qtyUnits;
  final int qtyGrams;
  final int currentStockUnits;
  final int currentStockGrams;

  const TransferLineItem({
    required this.productId,
    required this.productName,
    this.qtyUnits = 0,
    this.qtyGrams = 0,
    this.currentStockUnits = 0,
    this.currentStockGrams = 0,
  });
}

class TransferNotifier extends StateNotifier<TransferState> {
  final AppDatabase _db;
  final StockDao _stockDao;
  final MovementDao _movementDao;

  TransferNotifier(this._db)
    : _stockDao = StockDao(_db),
      _movementDao = MovementDao(_db),
      super(const TransferState()) {
    load();
  }

  Future<void> load() async {
    state = const TransferState(isLoading: true);
    try {
      final transfers =
          await (_db.select(_db.transfers)..orderBy([
                (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
              ]))
              .get();
      state = TransferState(transfers: transfers);
    } catch (e) {
      state = TransferState(error: 'فشل تحميل التحويلات: $e');
    }
  }

  Future<StockBalance?> getStockBalance(int productId) {
    return _stockDao.getBalance(productId, AppConstants.stockroomLocation);
  }

  Future<String?> createTransfer({
    String? notes,
    required int userId,
    required List<TransferLineItem> items,
  }) async {
    if (items.isEmpty) return 'يجب إضافة منتج واحد على الأقل';

    try {
      await _db.transaction(() async {
        final transferId = await _db
            .into(_db.transfers)
            .insert(
              TransfersCompanion.insert(notes: Value(notes), createdBy: userId),
            );

        for (final item in items) {
          final balance = await _stockDao.getBalance(
            item.productId,
            AppConstants.stockroomLocation,
          );

          final availableUnits = balance?.quantityUnits ?? 0;
          final availableGrams = balance?.quantityGrams ?? 0;

          if (availableUnits < item.qtyUnits ||
              availableGrams < item.qtyGrams) {
            throw Exception('الرصيد غير كافٍ للمنتج: ${item.productName}');
          }

          await _db
              .into(_db.transferItems)
              .insert(
                TransferItemsCompanion.insert(
                  transferId: transferId,
                  productId: item.productId,
                  qtyUnits: Value(item.qtyUnits),
                  qtyGrams: Value(item.qtyGrams),
                ),
              );

          await _stockDao.upsertBalance(
            item.productId,
            AppConstants.stockroomLocation,
            unitsDelta: -item.qtyUnits,
            gramsDelta: -item.qtyGrams,
          );
          await _stockDao.upsertBalance(
            item.productId,
            AppConstants.supermarketLocation,
            unitsDelta: item.qtyUnits,
            gramsDelta: item.qtyGrams,
          );

          await _movementDao.insert(
            StockMovementsCompanion.insert(
              productId: item.productId,
              location: AppConstants.stockroomLocation,
              type: StockMovementType.transferOut.name,
              qtyUnits: Value(-item.qtyUnits),
              qtyGrams: Value(-item.qtyGrams),
              createdBy: userId,
            ),
          );
          await _movementDao.insert(
            StockMovementsCompanion.insert(
              productId: item.productId,
              location: AppConstants.supermarketLocation,
              type: StockMovementType.transferIn.name,
              qtyUnits: Value(item.qtyUnits),
              qtyGrams: Value(item.qtyGrams),
              createdBy: userId,
            ),
          );
        }
      });

      await load();
      return null;
    } catch (e) {
      return 'فشل إنشاء التحويل: $e';
    }
  }

  Future<List<TransferItem>> getItems(int transferId) async {
    return (_db.select(
      _db.transferItems,
    )..where((i) => i.transferId.equals(transferId))).get();
  }
}

final transferProvider = StateNotifierProvider<TransferNotifier, TransferState>(
  (ref) {
    return TransferNotifier(ref.watch(databaseProvider));
  },
);
