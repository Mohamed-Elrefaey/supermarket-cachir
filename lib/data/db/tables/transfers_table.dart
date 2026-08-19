import 'package:drift/drift.dart';
import 'users_table.dart';

class Transfers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get createdBy => integer().references(Users, #id)();
}
