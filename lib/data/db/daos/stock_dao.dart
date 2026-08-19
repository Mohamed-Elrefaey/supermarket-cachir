import 'package:drift/drift.dart';

import '../database.dart';

class StockDao {
  final AppDatabase _db;
  StockDao(this._db);

  Future<StockBalance?> getBalance(int productId, String location) =>
      (_db.select(_db.stockBalances)..where(
            (s) => s.productId.equals(productId) & s.location.equals(location),
          ))
          .getSingleOrNull();

  Future<List<StockBalance>> getByLocation(String location) => (_db.select(
    _db.stockBalances,
  )..where((s) => s.location.equals(location))).get();

  Future<void> upsertBalance(
    int productId,
    String location, {
    int unitsDelta = 0,
    int gramsDelta = 0,
  }) async {
    final existing = await getBalance(productId, location);
    if (existing == null) {
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: productId,
              location: location,
              quantityUnits: Value(unitsDelta),
              quantityGrams: Value(gramsDelta),
            ),
          );
    } else {
      await (_db.update(_db.stockBalances)..where(
            (s) => s.productId.equals(productId) & s.location.equals(location),
          ))
          .write(
            StockBalancesCompanion(
              quantityUnits: Value(existing.quantityUnits + unitsDelta),
              quantityGrams: Value(existing.quantityGrams + gramsDelta),
            ),
          );
    }
  }

  Future<void> setBalance(
    int productId,
    String location, {
    required int units,
    required int grams,
  }) async {
    final existing = await getBalance(productId, location);
    if (existing == null) {
      await _db
          .into(_db.stockBalances)
          .insert(
            StockBalancesCompanion.insert(
              productId: productId,
              location: location,
              quantityUnits: Value(units),
              quantityGrams: Value(grams),
            ),
          );
    } else {
      await (_db.update(_db.stockBalances)..where(
            (s) => s.productId.equals(productId) & s.location.equals(location),
          ))
          .write(
            StockBalancesCompanion(
              quantityUnits: Value(units),
              quantityGrams: Value(grams),
            ),
          );
    }
  }
}
