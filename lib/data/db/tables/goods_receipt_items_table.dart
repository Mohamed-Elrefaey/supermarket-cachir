import 'package:drift/drift.dart';
import 'goods_receipts_table.dart';
import 'products_table.dart';

class GoodsReceiptItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get receiptId => integer().references(GoodsReceipts, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get qtyUnits => integer().withDefault(const Constant(0))();
  IntColumn get qtyGrams => integer().withDefault(const Constant(0))();
  IntColumn get unitCost => integer()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
}
