import 'package:drift/drift.dart';
import 'package:pos_supermarket/data/db/database.dart';

class CodeGenerator {
  final AppDatabase _db;

  CodeGenerator(this._db);

  Future<String> generateWeightCode() async {
    final counter = await (_db.select(
      _db.barcodeCounters,
    )..where((c) => c.prefix.equals('100'))).getSingleOrNull();

    final nextNumber = (counter?.lastNumber ?? 0) + 1;

    await (_db.update(_db.barcodeCounters)
          ..where((c) => c.prefix.equals('100')))
        .write(const BarcodeCountersCompanion(lastNumber: Value(0)));

    await (_db.update(_db.barcodeCounters)
          ..where((c) => c.prefix.equals('100')))
        .write(BarcodeCountersCompanion(lastNumber: Value(nextNumber)));

    final suffix = nextNumber.toString().padLeft(4, '0');
    return '100$suffix';
  }

  Future<String> generateInternalCode() async {
    final counter = await (_db.select(
      _db.barcodeCounters,
    )..where((c) => c.prefix.equals('200'))).getSingleOrNull();

    final nextNumber = (counter?.lastNumber ?? 0) + 1;

    await (_db.update(_db.barcodeCounters)
          ..where((c) => c.prefix.equals('200')))
        .write(BarcodeCountersCompanion(lastNumber: Value(nextNumber)));

    final suffix = nextNumber.toString().padLeft(7, '0');
    return '200$suffix';
  }
}
