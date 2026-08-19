import 'package:drift/drift.dart';
import 'suppliers_table.dart';
import 'users_table.dart';

class GoodsReceipts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().references(Suppliers, #id).nullable()();
  TextColumn get reference => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get totalCost => integer().withDefault(const Constant(0))();
  BoolColumn get fromDrawer => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get createdBy => integer().references(Users, #id)();
}
