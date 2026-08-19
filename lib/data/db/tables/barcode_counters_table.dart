import 'package:drift/drift.dart';

class BarcodeCounters extends Table {
  TextColumn get prefix => text().unique()();
  IntColumn get lastNumber => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {prefix};
}
