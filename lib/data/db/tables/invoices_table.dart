import 'package:drift/drift.dart';
import 'shifts_table.dart';
import 'users_table.dart';

class Invoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get shiftId => integer().references(Shifts, #id)();
  IntColumn get cashierId => integer().references(Users, #id)();
  IntColumn get subtotal => integer()();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get total => integer()();
  TextColumn get returnStatus => text().withDefault(const Constant('none'))();
  TextColumn get barcode => text().nullable()();
  IntColumn get number => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
