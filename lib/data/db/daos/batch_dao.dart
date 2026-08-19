import 'package:drift/drift.dart';

import '../database.dart';

/// Data access for product expiry batches (دفعات الصلاحية). Batches are an
/// expiry overlay on stock and are consumed earliest-expiry-first (FIFO).
class BatchDao {
  final AppDatabase _db;
  BatchDao(this._db);

  /// All batches for a product, earliest expiry first.
  Future<List<ProductBatch>> getByProduct(int productId) =>
      (_db.select(_db.productBatches)
            ..where((b) => b.productId.equals(productId))
            ..orderBy([(b) => OrderingTerm(expression: b.expiryDate)]))
          .get();

  Future<int> insertBatch(ProductBatchesCompanion batch) =>
      _db.into(_db.productBatches).insert(batch);

  Future<void> deleteBatch(int id) =>
      (_db.delete(_db.productBatches)..where((b) => b.id.equals(id))).go();

  /// All batches expiring on/before [threshold] (includes already-expired),
  /// joined with their product, earliest expiry first. Empty (0-qty) batches
  /// are excluded.
  Future<List<(ProductBatch, Product)>> getExpiringBatches(
    DateTime threshold,
  ) async {
    final query =
        _db.select(_db.productBatches).join([
            innerJoin(
              _db.products,
              _db.products.id.equalsExp(_db.productBatches.productId),
            ),
          ])
          ..where(
            _db.productBatches.expiryDate.isSmallerOrEqualValue(threshold) &
                (_db.productBatches.quantityUnits.isBiggerThanValue(0) |
                    _db.productBatches.quantityGrams.isBiggerThanValue(0)),
          )
          ..orderBy([OrderingTerm(expression: _db.productBatches.expiryDate)]);
    final rows = await query.get();
    return rows
        .map(
          (r) => (r.readTable(_db.productBatches), r.readTable(_db.products)),
        )
        .toList();
  }

  /// Consumes [units]/[grams] from a product's batches, earliest expiry first.
  /// Fully-consumed batches are deleted. Any shortfall beyond what the batches
  /// hold is ignored (that portion of stock simply wasn't expiry-tracked).
  Future<void> consumeFifo(
    int productId, {
    int units = 0,
    int grams = 0,
  }) async {
    if (units <= 0 && grams <= 0) return;
    final batches = await getByProduct(productId);
    var remUnits = units;
    var remGrams = grams;

    for (final b in batches) {
      if (remUnits <= 0 && remGrams <= 0) break;
      final takeUnits = remUnits > 0
          ? (remUnits < b.quantityUnits ? remUnits : b.quantityUnits)
          : 0;
      final takeGrams = remGrams > 0
          ? (remGrams < b.quantityGrams ? remGrams : b.quantityGrams)
          : 0;
      if (takeUnits == 0 && takeGrams == 0) continue;

      final newUnits = b.quantityUnits - takeUnits;
      final newGrams = b.quantityGrams - takeGrams;
      remUnits -= takeUnits;
      remGrams -= takeGrams;

      if (newUnits <= 0 && newGrams <= 0) {
        await deleteBatch(b.id);
      } else {
        await (_db.update(
          _db.productBatches,
        )..where((t) => t.id.equals(b.id))).write(
          ProductBatchesCompanion(
            quantityUnits: Value(newUnits),
            quantityGrams: Value(newGrams),
          ),
        );
      }
    }
  }
}
