import 'package:drift/drift.dart';
import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/errors/app_failure.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/movement_dao.dart';

class InventoryService {
  final AppDatabase _db;
  final StockDao _stockDao;
  final MovementDao _movementDao;

  InventoryService(this._db)
    : _stockDao = StockDao(_db),
      _movementDao = MovementDao(_db);

  FutureResult<void> receiveProduct(
    int productId,
    int userId, {
    int units = 0,
    int grams = 0,
  }) async {
    try {
      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          AppConstants.stockroomLocation,
          unitsDelta: units,
          gramsDelta: grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.stockroomLocation,
            type: StockMovementType.receiving.name,
            qtyUnits: Value(units),
            qtyGrams: Value(grams),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  FutureResult<void> transferStock(
    int productId,
    int userId, {
    required int units,
    required int grams,
  }) async {
    try {
      final balance = await _stockDao.getBalance(
        productId,
        AppConstants.stockroomLocation,
      );
      if (balance == null) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.stockroomLocation,
          ),
        );
      }
      if (balance.quantityUnits < units || balance.quantityGrams < grams) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.stockroomLocation,
          ),
        );
      }

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          AppConstants.stockroomLocation,
          unitsDelta: -units,
          gramsDelta: -grams,
        );
        await _stockDao.upsertBalance(
          productId,
          AppConstants.supermarketLocation,
          unitsDelta: units,
          gramsDelta: grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.stockroomLocation,
            type: StockMovementType.transferOut.name,
            qtyUnits: Value(-units),
            qtyGrams: Value(-grams),
            createdBy: userId,
          ),
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.supermarketLocation,
            type: StockMovementType.transferIn.name,
            qtyUnits: Value(units),
            qtyGrams: Value(grams),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  /// Reverse transfer: supermarket → stockroom.
  /// Mirrors [transferStock] but the source is the supermarket location
  /// (e.g. cashier moves overstock back to the warehouse).
  FutureResult<void> transferStockBack(
    int productId,
    int userId, {
    required int units,
    required int grams,
  }) async {
    try {
      final balance = await _stockDao.getBalance(
        productId,
        AppConstants.supermarketLocation,
      );
      if (balance == null ||
          balance.quantityUnits < units ||
          balance.quantityGrams < grams) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.supermarketLocation,
          ),
        );
      }

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          AppConstants.supermarketLocation,
          unitsDelta: -units,
          gramsDelta: -grams,
        );
        await _stockDao.upsertBalance(
          productId,
          AppConstants.stockroomLocation,
          unitsDelta: units,
          gramsDelta: grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.supermarketLocation,
            type: StockMovementType.transferOut.name,
            qtyUnits: Value(-units),
            qtyGrams: Value(-grams),
            createdBy: userId,
          ),
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.stockroomLocation,
            type: StockMovementType.transferIn.name,
            qtyUnits: Value(units),
            qtyGrams: Value(grams),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  FutureResult<void> sellProduct(
    int productId,
    int userId, {
    int units = 0,
    int grams = 0,
  }) async {
    try {
      final balance = await _stockDao.getBalance(
        productId,
        AppConstants.supermarketLocation,
      );
      if (balance == null) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.supermarketLocation,
          ),
        );
      }
      if (balance.quantityUnits < units || balance.quantityGrams < grams) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.supermarketLocation,
          ),
        );
      }

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          AppConstants.supermarketLocation,
          unitsDelta: -units,
          gramsDelta: -grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.supermarketLocation,
            type: StockMovementType.sale.name,
            qtyUnits: Value(-units),
            qtyGrams: Value(-grams),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  /// Restore stock to supermarket as part of a return.
  /// Writes a stock_movements row with type=returnSale and refInvoiceId set.
  /// NOTE: This is NOT wrapped in its own transaction — caller must wrap
  /// the entire return flow (returns + return_items + N×returnProduct) in
  /// a single Drift transaction for atomicity.
  Future<void> returnProductWithinTx(
    int productId,
    int userId,
    int invoiceId, {
    int units = 0,
    int grams = 0,
  }) async {
    await _stockDao.upsertBalance(
      productId,
      AppConstants.supermarketLocation,
      unitsDelta: units,
      gramsDelta: grams,
    );
    await _movementDao.insert(
      StockMovementsCompanion.insert(
        productId: productId,
        location: AppConstants.supermarketLocation,
        type: StockMovementType.returnSale.name,
        qtyUnits: Value(units),
        qtyGrams: Value(grams),
        refInvoiceId: Value<int?>(invoiceId),
        createdBy: userId,
      ),
    );
  }

  FutureResult<void> wasteProduct(
    int productId,
    int userId, {
    required int grams,
  }) async {
    try {
      final balance = await _stockDao.getBalance(
        productId,
        AppConstants.supermarketLocation,
      );
      if (balance == null || balance.quantityGrams < grams) {
        return (
          null,
          AppFailure.insufficientStock(
            productName: '',
            location: AppConstants.supermarketLocation,
          ),
        );
      }

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          AppConstants.supermarketLocation,
          gramsDelta: -grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: AppConstants.supermarketLocation,
            type: StockMovementType.waste.name,
            qtyGrams: Value(-grams),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  FutureResult<void> damageProduct(
    int productId,
    int userId,
    String location, {
    int units = 0,
    int grams = 0,
    String? reason,
  }) async {
    try {
      final balance = await _stockDao.getBalance(productId, location);
      if (balance == null) {
        return (
          null,
          AppFailure.insufficientStock(productName: '', location: location),
        );
      }
      if (balance.quantityUnits < units || balance.quantityGrams < grams) {
        return (
          null,
          AppFailure.insufficientStock(productName: '', location: location),
        );
      }

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          location,
          unitsDelta: -units,
          gramsDelta: -grams,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: location,
            type: StockMovementType.damage.name,
            qtyUnits: Value(-units),
            qtyGrams: Value(-grams),
            reason: Value<String?>(reason),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }

  FutureResult<void> stocktakeAdjust(
    int productId,
    int userId,
    String location, {
    required int currentUnits,
    required int currentGrams,
    required int countedUnits,
    required int countedGrams,
  }) async {
    try {
      final unitsDiff = countedUnits - currentUnits;
      final gramsDiff = countedGrams - currentGrams;

      await _db.transaction(() async {
        await _stockDao.upsertBalance(
          productId,
          location,
          unitsDelta: unitsDiff,
          gramsDelta: gramsDiff,
        );
        await _movementDao.insert(
          StockMovementsCompanion.insert(
            productId: productId,
            location: location,
            type: StockMovementType.stocktakeAdjust.name,
            qtyUnits: Value(unitsDiff),
            qtyGrams: Value(gramsDiff),
            createdBy: userId,
          ),
        );
      });
      return (null, null);
    } catch (e) {
      return (null, AppFailure.database(e.toString()));
    }
  }
}
