import 'package:drift/drift.dart';

import '../database.dart';

class MovementDao {
  final AppDatabase _db;
  MovementDao(this._db);

  Future<int> insert(StockMovementsCompanion movement) =>
      _db.into(_db.stockMovements).insert(movement);

  Future<List<StockMovement>> getByProduct(int productId) =>
      (_db.select(_db.stockMovements)
            ..where((m) => m.productId.equals(productId))
            ..orderBy([
              (m) => OrderingTerm(
                expression: m.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  Future<List<StockMovement>> getByLocation(String location) =>
      (_db.select(_db.stockMovements)
            ..where((m) => m.location.equals(location))
            ..orderBy([
              (m) => OrderingTerm(
                expression: m.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  Future<List<StockMovement>> getByType(String type) =>
      (_db.select(_db.stockMovements)
            ..where((m) => m.type.equals(type))
            ..orderBy([
              (m) => OrderingTerm(
                expression: m.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  Future<List<StockMovement>> getByDateRange(DateTime from, DateTime to) =>
      (_db.select(_db.stockMovements)
            ..where((m) => m.createdAt.isBetweenValues(from, to))
            ..orderBy([
              (m) => OrderingTerm(
                expression: m.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();
}
