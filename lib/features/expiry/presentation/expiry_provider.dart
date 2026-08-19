import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/batch_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

/// One expiry-tracked row in the "قارب الانتهاء" tab. Wraps either a product
/// batch (a dated quantity) or, for backward compatibility, a product carrying
/// a single product-level expiry date and no batches.
class ExpiryEntry {
  final Product product;
  final DateTime expiryDate;

  /// The batch id when this row is a batch; null for a product-level expiry.
  final int? batchId;

  /// Quantity in this batch (units for piece products, grams for weight).
  /// Null when it's a product-level expiry (no per-batch quantity).
  final int? quantityUnits;
  final int? quantityGrams;

  const ExpiryEntry({
    required this.product,
    required this.expiryDate,
    this.batchId,
    this.quantityUnits,
    this.quantityGrams,
  });
}

class ExpiryGroup {
  final List<ExpiryEntry> expired;
  final List<ExpiryEntry> expiringWeek;
  final List<ExpiryEntry> expiringMonth;

  const ExpiryGroup({
    this.expired = const [],
    this.expiringWeek = const [],
    this.expiringMonth = const [],
  });
}

class ExpiryState {
  final ExpiryGroup? group;
  final bool isLoading;
  final String? error;

  const ExpiryState({this.group, this.isLoading = false, this.error});
}

class ExpiryNotifier extends StateNotifier<ExpiryState> {
  final AppDatabase _db;
  final StockDao _stockDao;
  StreamSubscription<void>? _sub;

  ExpiryNotifier(this._db)
    : _stockDao = StockDao(_db),
      super(const ExpiryState()) {
    load();
    // Auto-refresh whenever batches, products, or stock change — so newly
    // added دفعات show up in the tab without needing a manual reload.
    _sub = _db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            _db.productBatches,
            _db.products,
            _db.stockBalances,
          ]),
        )
        .listen((_) {
          if (mounted) load();
        });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    state = const ExpiryState(isLoading: true);
    try {
      final now = TimeUtils.egyptNow();
      final weekEnd = now.add(const Duration(days: 7));
      final monthEnd = now.add(const Duration(days: 30));

      final entries = <ExpiryEntry>[];

      // 1) Product batches (دفعات) — a dated quantity each.
      final batchDao = BatchDao(_db);
      final batches = await batchDao.getExpiringBatches(monthEnd);
      final batchedProductIds = <int>{};
      for (final (b, p) in batches) {
        batchedProductIds.add(p.id);
        entries.add(
          ExpiryEntry(
            product: p,
            expiryDate: b.expiryDate,
            batchId: b.id,
            quantityUnits: b.quantityUnits,
            quantityGrams: b.quantityGrams,
          ),
        );
      }

      // 2) Legacy product-level expiry — only for products WITHOUT batches, so
      //    we don't double-list the same stock.
      final withProductExpiry =
          await (_db.select(_db.products)..where(
                (p) =>
                    p.expiryDate.isNotNull() &
                    p.expiryDate.isSmallerThanValue(monthEnd),
              ))
              .get();
      for (final p in withProductExpiry) {
        if (batchedProductIds.contains(p.id)) continue;
        entries.add(ExpiryEntry(product: p, expiryDate: p.expiryDate!));
      }

      entries.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

      final expired = entries.where((e) => e.expiryDate.isBefore(now)).toList();
      final expiringWeek = entries
          .where(
            (e) =>
                !e.expiryDate.isBefore(now) && e.expiryDate.isBefore(weekEnd),
          )
          .toList();
      final expiringMonth = entries
          .where(
            (e) =>
                !e.expiryDate.isBefore(weekEnd) &&
                e.expiryDate.isBefore(monthEnd),
          )
          .toList();

      state = ExpiryState(
        group: ExpiryGroup(
          expired: expired,
          expiringWeek: expiringWeek,
          expiringMonth: expiringMonth,
        ),
      );
    } catch (e) {
      state = ExpiryState(error: 'فشل التحميل: $e');
    }
  }

  Future<String?> markExpired(
    int productId,
    int userId, {
    int units = 0,
    int grams = 0,
    String? location,
  }) async {
    try {
      final loc = location ?? AppConstants.supermarketLocation;
      final balance = await _stockDao.getBalance(productId, loc);
      final actualUnits = balance?.quantityUnits ?? 0;
      final actualGrams = balance?.quantityGrams ?? 0;

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          loc,
          unitsDelta: -actualUnits,
          gramsDelta: -actualGrams,
        );
        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                productId: productId,
                location: loc,
                type: StockMovementType.waste.name,
                qtyUnits: Value(-actualUnits),
                qtyGrams: Value(-actualGrams),
                reason: Value('منتهي الصلاحية'),
                createdBy: userId,
              ),
            );
      });

      await load();
      return null;
    } catch (e) {
      return 'فشل معالجة المنتج: $e';
    }
  }

  /// Marks a single expiry batch as waste: removes the batch and deducts its
  /// quantity from stock (stockroom first, then the supermarket shelf).
  Future<String?> markBatchExpired(
    int batchId,
    int productId,
    int units,
    int grams,
    int userId,
  ) async {
    try {
      await _db.transaction(() async {
        var remUnits = units;
        var remGrams = grams;
        for (final loc in const [
          AppConstants.stockroomLocation,
          AppConstants.supermarketLocation,
        ]) {
          if (remUnits <= 0 && remGrams <= 0) break;
          final bal = await _stockDao.getBalance(productId, loc);
          final availU = bal?.quantityUnits ?? 0;
          final availG = bal?.quantityGrams ?? 0;
          final takeU = remUnits <= 0
              ? 0
              : (remUnits < availU ? remUnits : (availU > 0 ? availU : 0));
          final takeG = remGrams <= 0
              ? 0
              : (remGrams < availG ? remGrams : (availG > 0 ? availG : 0));
          if (takeU == 0 && takeG == 0) continue;
          await _stockDao.upsertBalance(
            productId,
            loc,
            unitsDelta: -takeU,
            gramsDelta: -takeG,
          );
          await _db
              .into(_db.stockMovements)
              .insert(
                StockMovementsCompanion.insert(
                  productId: productId,
                  location: loc,
                  type: StockMovementType.waste.name,
                  qtyUnits: Value(-takeU),
                  qtyGrams: Value(-takeG),
                  reason: const Value('منتهي الصلاحية'),
                  createdBy: userId,
                ),
              );
          remUnits -= takeU;
          remGrams -= takeG;
        }
        await (_db.delete(
          _db.productBatches,
        )..where((b) => b.id.equals(batchId))).go();
      });
      await load();
      return null;
    } catch (e) {
      return 'فشل معالجة الدفعة: $e';
    }
  }
}

final expiryProvider = StateNotifierProvider<ExpiryNotifier, ExpiryState>((
  ref,
) {
  return ExpiryNotifier(ref.watch(databaseProvider));
});
