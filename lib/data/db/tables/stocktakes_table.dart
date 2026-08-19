import 'package:drift/drift.dart';
import 'users_table.dart';

class Stocktakes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get location => text()();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get createdBy => integer().references(Users, #id)();
  DateTimeColumn get completedAt => dateTime().nullable()();
}
