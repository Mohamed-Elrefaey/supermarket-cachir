import 'package:drift/drift.dart';
import 'invoices_table.dart';

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  TextColumn get method => text()();
  IntColumn get amount => integer()();
  IntColumn get changeGiven => integer().withDefault(const Constant(0))();
}
