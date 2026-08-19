import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/movement_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class StocktakeItemEntry {
  final Product product;
  final int expectedUnits;
  final int expectedGrams;
  int countedUnits;
  int countedGrams;

  StocktakeItemEntry({
    required this.product,
    this.expectedUnits = 0,
    this.expectedGrams = 0,
    this.countedUnits = 0,
    this.countedGrams = 0,
  });

  int get varianceUnits => countedUnits - expectedUnits;
  int get varianceGrams => countedGrams - expectedGrams;
}

class StocktakeState {
  final List<Stocktake> stocktakes;
  final bool isLoading;
  final String? error;

  const StocktakeState({
    this.stocktakes = const [],
    this.isLoading = false,
    this.error,
  });
}

class StocktakeNotifier extends StateNotifier<StocktakeState> {
  final AppDatabase _db;
  final StockDao _stockDao;
  final MovementDao _movementDao;

  StocktakeNotifier(this._db)
    : _stockDao = StockDao(_db),
      _movementDao = MovementDao(_db),
      super(const StocktakeState());

  Future<void> load() async {
    state = const StocktakeState(isLoading: true);
    try {
      final stocktakes =
          await (_db.select(_db.stocktakes)..orderBy([
                (s) => OrderingTerm(
                  expression: s.createdAt,
                  mode: OrderingMode.desc,
                ),
              ]))
              .get();
      state = StocktakeState(stocktakes: stocktakes);
    } catch (e) {
      state = StocktakeState(error: e.toString());
    }
  }

  Future<int?> createDraft(String location, int userId) async {
    try {
      final id = await _db
          .into(_db.stocktakes)
          .insert(
            StocktakesCompanion.insert(location: location, createdBy: userId),
          );
      await load();
      return id;
    } catch (_) {
      return null;
    }
  }

  Future<String?> completeStocktake(
    int stocktakeId,
    String location,
    List<StocktakeItemEntry> entries,
    int userId,
  ) async {
    try {
      await _db.transaction(() async {
        for (final entry in entries) {
          await _db
              .into(_db.stocktakeItems)
              .insert(
                StocktakeItemsCompanion.insert(
                  stocktakeId: stocktakeId,
                  productId: entry.product.id,
                  expectedQtyUnits: Value(entry.expectedUnits),
                  expectedQtyGrams: Value(entry.expectedGrams),
                  countedQtyUnits: Value(entry.countedUnits),
                  countedQtyGrams: Value(entry.countedGrams),
                  varianceUnits: Value(entry.varianceUnits),
                  varianceGrams: Value(entry.varianceGrams),
                ),
              );

          final diffUnits = entry.countedUnits - entry.expectedUnits;
          final diffGrams = entry.countedGrams - entry.expectedGrams;
          if (diffUnits != 0 || diffGrams != 0) {
            await _stockDao.setBalance(
              entry.product.id,
              location,
              units: entry.countedUnits,
              grams: entry.countedGrams,
            );
            await _movementDao.insert(
              StockMovementsCompanion.insert(
                productId: entry.product.id,
                location: location,
                type: StockMovementType.stocktakeAdjust.name,
                qtyUnits: Value(diffUnits),
                qtyGrams: Value(diffGrams),
                createdBy: userId,
              ),
            );
          }
        }

        await (_db.update(
          _db.stocktakes,
        )..where((s) => s.id.equals(stocktakeId))).write(
          StocktakesCompanion(
            status: Value('completed'),
            completedAt: Value(DateTime.now()),
          ),
        );
      });
      await load();
      return null;
    } catch (e) {
      return 'فشل إتمام الجرد: $e';
    }
  }

  Future<StockBalance?> getBalance(int productId, String location) =>
      _stockDao.getBalance(productId, location);
}

final stocktakeProvider =
    StateNotifierProvider<StocktakeNotifier, StocktakeState>((ref) {
      final notifier = StocktakeNotifier(ref.watch(databaseProvider));
      notifier.load();
      return notifier;
    });
