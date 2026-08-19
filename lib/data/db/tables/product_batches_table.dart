import 'package:drift/drift.dart';
import 'products_table.dart';

/// A quantity of a product that shares one expiry date (a "دفعة"/lot). The same
/// product can have several batches with different expiry dates. Batches are an
/// expiry-tracking overlay on top of [StockBalances]; they are consumed
/// earliest-expiry-first (FIFO) as the product sells.
@DataClassName('ProductBatch')
class ProductBatches extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  DateTimeColumn get expiryDate => dateTime()();
  IntColumn get quantityUnits => integer().withDefault(const Constant(0))();
  IntColumn get quantityGrams => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
