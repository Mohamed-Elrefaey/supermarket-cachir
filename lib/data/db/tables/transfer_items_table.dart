import 'package:drift/drift.dart';
import 'transfers_table.dart';
import 'products_table.dart';

class TransferItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get transferId => integer().references(Transfers, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get qtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get qtyGrams => integer().withDefault(const Constant(0))();
}
