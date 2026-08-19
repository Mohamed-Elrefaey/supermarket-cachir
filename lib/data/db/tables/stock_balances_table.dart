import 'package:drift/drift.dart';
import 'products_table.dart';

class StockBalances extends Table {
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get location => text()();
  IntColumn get quantityUnits => integer().withDefault(const Constant(0))();
  IntColumn get quantityGrams => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {productId, location};
}
