import 'package:drift/drift.dart';
import 'products_table.dart';
import 'invoices_table.dart';
import 'transfers_table.dart';
import 'stocktakes_table.dart';
import 'users_table.dart';

class StockMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get location => text()();
  TextColumn get type => text()();
  IntColumn get qtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get qtyGrams => integer().withDefault(const Constant(0))();
  IntColumn get unitCostAtMove => integer().withDefault(const Constant(0))();
  TextColumn get reason => text().nullable()();
  IntColumn get refInvoiceId =>
      integer().references(Invoices, #id).nullable()();
  IntColumn get refTransferId =>
      integer().references(Transfers, #id).nullable()();
  IntColumn get refStocktakeId =>
      integer().references(Stocktakes, #id).nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get createdBy => integer().references(Users, #id)();
}
