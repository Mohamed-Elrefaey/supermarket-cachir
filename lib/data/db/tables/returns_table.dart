import 'package:drift/drift.dart';

import 'invoices_table.dart';
import 'shifts_table.dart';
import 'users_table.dart';

class Returns extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  IntColumn get cashierId => integer().references(Users, #id)();
  IntColumn get shiftId => integer().references(Shifts, #id)();
  TextColumn get reason => text()();
  IntColumn get totalValuePiastres => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
