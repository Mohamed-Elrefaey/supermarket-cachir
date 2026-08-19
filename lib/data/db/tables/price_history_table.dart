import 'package:drift/drift.dart';
import 'products_table.dart';
import 'users_table.dart';

class PriceHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get oldPrice => integer()();
  IntColumn get newPrice => integer()();
  DateTimeColumn get changedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get changedBy => integer().references(Users, #id)();
}
