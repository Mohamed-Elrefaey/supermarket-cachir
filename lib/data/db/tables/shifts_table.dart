import 'package:drift/drift.dart';
import 'users_table.dart';

class Shifts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cashierId => integer().references(Users, #id)();

  /// Name typed by the cashier when opening the shift. The shift owns its
  /// display name (not the users table), so it appears on receipts/reports.
  TextColumn get cashierName => text().withDefault(const Constant(''))();
  DateTimeColumn get openedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get closedAt => dateTime().nullable()();
  IntColumn get openingFloat => integer().withDefault(const Constant(0))();
  IntColumn get declaredCash => integer().nullable()();
  IntColumn get expectedCash => integer().nullable()();
  IntColumn get variance => integer().nullable()();
  IntColumn get shiftNumber => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();

  /// How the shift was closed: null/'manual' (cashier closed it normally) or
  /// 'auto_crash_recovery' (auto-closed on next startup after a crash/forced
  /// exit). Display/diagnostics only.
  TextColumn get closeReason => text().nullable()();

  /// True only for auto-closed shifts that haven't been resolved yet. Becomes
  /// false once the admin resumes the shift, or the cashier opens a new shift
  /// (which permanently locks this one from being resumed).
  BoolColumn get wasAutoClosedAndCanResume =>
      boolean().withDefault(const Constant(false))();
}
