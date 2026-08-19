import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';
import 'daos/product_dao.dart';
import 'daos/stock_dao.dart';
import 'daos/movement_dao.dart';
import 'daos/batch_dao.dart';
import 'daos/returns_dao.dart';
import 'daos/reports_dao.dart';
import '../services/inventory_service.dart';
import '../services/code_generator.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  ref.keepAlive();
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final productDaoProvider = Provider<ProductDao>((ref) {
  return ProductDao(ref.watch(databaseProvider));
});

final stockDaoProvider = Provider<StockDao>((ref) {
  return StockDao(ref.watch(databaseProvider));
});

final movementDaoProvider = Provider<MovementDao>((ref) {
  return MovementDao(ref.watch(databaseProvider));
});

final batchDaoProvider = Provider<BatchDao>((ref) {
  return BatchDao(ref.watch(databaseProvider));
});

final inventoryServiceProvider = Provider<InventoryService>((ref) {
  return InventoryService(ref.watch(databaseProvider));
});

final returnsDaoProvider = Provider<ReturnsDao>((ref) {
  return ReturnsDao(ref.watch(databaseProvider));
});

final reportsDaoProvider = Provider<ReportsDao>((ref) {
  return ReportsDao(ref.watch(databaseProvider));
});

final codeGeneratorProvider = Provider<CodeGenerator>((ref) {
  return CodeGenerator(ref.watch(databaseProvider));
});
