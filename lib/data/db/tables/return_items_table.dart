import 'package:drift/drift.dart';

import 'invoice_lines_table.dart';
import 'products_table.dart';
import 'returns_table.dart';

class ReturnItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get returnId => integer().references(Returns, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get invoiceLineId => integer().references(InvoiceLines, #id)();
  IntColumn get qtyUnits => integer().nullable()();
  IntColumn get qtyGrams => integer().nullable()();
  IntColumn get unitPricePiastres => integer()();
  IntColumn get lineValuePiastres => integer()();
}
