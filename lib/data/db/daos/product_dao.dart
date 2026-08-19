import 'package:drift/drift.dart';
import 'package:pos_supermarket/core/constants/app_constants.dart';

import '../database.dart';

class ProductDao {
  final AppDatabase _db;
  ProductDao(this._db);

  Future<List<Product>> getAll() => _db.select(_db.products).get();

  Future<List<Product>> search(String query) =>
      (_db.select(_db.products)..where(
            (p) =>
                p.nameAr.contains(query) |
                p.nameEn.contains(query) |
                p.sku.contains(query),
          ))
          .get();

  Future<Product?> getById(int id) => (_db.select(
    _db.products,
  )..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<Product?> getBySku(String sku) => (_db.select(
    _db.products,
  )..where((p) => p.sku.equals(sku))).getSingleOrNull();

  /// Look up a weight product by its 4-digit scale code (e.g. "0007").
  /// Used by the POS scan handler after parsing a scale barcode.
  Future<Product?> getByScaleCode(String code) =>
      (_db.select(_db.products)
            ..where((p) => p.scaleCode.equals(code) & p.isActive.equals(true))
            ..limit(1))
          .getSingleOrNull();

  Future<int> insert(ProductsCompanion product) =>
      _db.into(_db.products).insert(product);

  Future<bool> update(ProductsCompanion product) async {
    final count = await (_db.update(
      _db.products,
    )..where((p) => p.id.equals(product.id.value))).write(product);
    return count > 0;
  }

  Future<int> delete(int id) =>
      (_db.delete(_db.products)..where((p) => p.id.equals(id))).go();

  Future<List<Product>> getByType(ProductType type) =>
      (_db.select(_db.products)..where((p) => p.type.equals(type.name))).get();

  Future<List<Product>> getLowStock(String location) async {
    final balances = _db.stockBalances;
    final products = _db.products;
    final query = _db.select(products).join([
      innerJoin(
        balances,
        balances.productId.equalsExp(products.id) &
            balances.location.equals(location),
      ),
    ]);
    final rows = await query.get();
    return rows.map((r) => r.readTable(products)).toList();
  }

  Future<List<Product>> getNearExpiry({int days = 30}) {
    final threshold = DateTime.now().add(Duration(days: days));
    return (_db.select(_db.products)..where(
          (p) =>
              p.expiryDate.isNotNull() &
              p.expiryDate.isSmallerThanValue(threshold),
        ))
        .get();
  }
}
