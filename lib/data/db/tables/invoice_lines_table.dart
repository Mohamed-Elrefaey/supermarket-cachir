import 'package:drift/drift.dart';
import 'invoices_table.dart';
import 'products_table.dart';

class InvoiceLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().references(Invoices, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get productName => text()();
  IntColumn get qtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get qtyGrams => integer().withDefault(const Constant(0))();
  IntColumn get unitPrice => integer()();
  IntColumn get lineTotal => integer()();
}
