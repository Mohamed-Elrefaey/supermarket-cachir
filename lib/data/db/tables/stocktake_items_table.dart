import 'package:drift/drift.dart';
import 'stocktakes_table.dart';
import 'products_table.dart';

class StocktakeItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get stocktakeId => integer().references(Stocktakes, #id)();
  IntColumn get productId => integer().references(Products, #id)();

  /// Which location this count entry is for. NULL = legacy row that inherits
  /// the parent Stocktake's `location`. New rows (created after schema v5)
  /// MUST set this — it's the only way to distinguish supermarket vs.
  /// stockroom counts when the parent stocktake covers both.
  TextColumn get location => text().nullable()();
  IntColumn get expectedQtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get expectedQtyGrams => integer().withDefault(const Constant(0))();
  IntColumn get countedQtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get countedQtyGrams => integer().withDefault(const Constant(0))();
  IntColumn get varianceUnits => integer().withDefault(const Constant(0))();
  IntColumn get varianceGrams => integer().withDefault(const Constant(0))();
}
