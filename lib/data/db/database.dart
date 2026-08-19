import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import 'package:pos_supermarket/core/utils/pin_hasher.dart';

import 'tables/products_table.dart';
import 'tables/stock_balances_table.dart';
import 'tables/stock_movements_table.dart';
import 'tables/suppliers_table.dart';
import 'tables/goods_receipts_table.dart';
import 'tables/goods_receipt_items_table.dart';
import 'tables/transfers_table.dart';
import 'tables/transfer_items_table.dart';
import 'tables/shifts_table.dart';
import 'tables/invoices_table.dart';
import 'tables/invoice_lines_table.dart';
import 'tables/payments_table.dart';
import 'tables/price_history_table.dart';
import 'tables/stocktakes_table.dart';
import 'tables/stocktake_items_table.dart';
import 'tables/users_table.dart';
import 'tables/audit_log_table.dart';
import 'tables/app_settings_table.dart';
import 'tables/barcode_counters_table.dart';
import 'tables/returns_table.dart';
import 'tables/return_items_table.dart';
import 'tables/product_batches_table.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    StockBalances,
    StockMovements,
    Suppliers,
    GoodsReceipts,
    GoodsReceiptItems,
    Transfers,
    TransferItems,
    Shifts,
    Invoices,
    InvoiceLines,
    Payments,
    PriceHistory,
    Stocktakes,
    StocktakeItems,
    Users,
    AuditLog,
    AppSettings,
    BarcodeCounters,
    Returns,
    ReturnItems,
    ProductBatches,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 16;

  /// Indexes on hot columns — make the reports/dashboard aggregations and
  /// date-range scans fast even with tens of thousands of rows.
  Future<void> _createIndexes() async {
    const stmts = [
      'CREATE INDEX IF NOT EXISTS idx_invoices_created ON invoices(created_at)',
      'CREATE INDEX IF NOT EXISTS idx_invoices_shift ON invoices(shift_id)',
      'CREATE INDEX IF NOT EXISTS idx_invoice_lines_invoice ON invoice_lines(invoice_id)',
      'CREATE INDEX IF NOT EXISTS idx_invoice_lines_product ON invoice_lines(product_id)',
      'CREATE INDEX IF NOT EXISTS idx_payments_invoice ON payments(invoice_id)',
      'CREATE INDEX IF NOT EXISTS idx_movements_created ON stock_movements(created_at)',
      'CREATE INDEX IF NOT EXISTS idx_movements_type ON stock_movements(type)',
      'CREATE INDEX IF NOT EXISTS idx_movements_product ON stock_movements(product_id)',
      'CREATE INDEX IF NOT EXISTS idx_returns_created ON returns(created_at)',
      'CREATE INDEX IF NOT EXISTS idx_stock_balances_product ON stock_balances(product_id)',
      // Enforce one scale code per weight product (safety net beyond app
      // validation). Partial index → piece products (NULL scale_code) are
      // exempt and can coexist freely.
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_scale_code ON products(scale_code) WHERE scale_code IS NOT NULL',
    ];
    for (final s in stmts) {
      await customStatement(s);
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
      await _seedInitialData();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(goodsReceipts, goodsReceipts.totalCost);
        await m.addColumn(goodsReceipts, goodsReceipts.fromDrawer);
      }
      if (from < 3) {
        await m.addColumn(shifts, shifts.shiftNumber);
      }
      if (from < 4) {
        await m.addColumn(invoices, invoices.returnStatus);
        await m.createTable(returns);
        await m.createTable(returnItems);
      }
      if (from < 5) {
        await m.addColumn(stocktakeItems, stocktakeItems.location);
      }
      if (from < 6) {
        await m.addColumn(invoices, invoices.barcode);
      }
      if (from < 7) {
        await m.addColumn(invoices, invoices.number);
      }
      if (from < 8) {
        await m.addColumn(products, products.piecesPerCarton);
      }
      if (from < 9) {
        await m.addColumn(products, products.category);
      }
      if (from < 10) {
        // Hash any existing plaintext PINs (column was misnamed pinHash
        // but stored raw text). Skip values that already look hashed.
        final rows = await customSelect('SELECT id, pin_hash FROM users').get();
        for (final row in rows) {
          final id = row.read<int>('id');
          final current = row.read<String>('pin_hash');
          if (current.isEmpty || PinHasher.looksHashed(current)) continue;
          await customStatement('UPDATE users SET pin_hash = ? WHERE id = ?', [
            PinHasher.hash(current),
            id,
          ]);
        }
      }
      if (from < 11) {
        await m.addColumn(shifts, shifts.cashierName);
      }
      if (from < 12) {
        await m.addColumn(shifts, shifts.closeReason);
        await m.addColumn(shifts, shifts.wasAutoClosedAndCanResume);
      }
      if (from < 13) {
        await _createIndexes();
      }
      if (from < 14) {
        await m.addColumn(products, products.scaleCode);
        await _createIndexes();
      }
      if (from < 15) {
        // Default true → existing weight products keep current behavior.
        await m.addColumn(products, products.tracksInventory);
      }
      if (from < 16) {
        await m.createTable(productBatches);
      }
    },
  );

  Future<void> _seedInitialData() async {
    await batch((b) {
      b.insertAll(users, [
        UsersCompanion.insert(
          name: 'مدير النظام',
          role: 'owner',
          pinHash: PinHasher.hash('0000'),
        ),
        UsersCompanion.insert(
          name: 'كاشير',
          role: 'cashier',
          pinHash: '', // no PIN — cashier needs no auth
        ),
      ]);
      b.insertAll(appSettings, [
        AppSettingsCompanion.insert(key: 'store_name', value: 'سوبر ماركت'),
        AppSettingsCompanion.insert(key: 'store_address', value: ''),
        AppSettingsCompanion.insert(key: 'store_phone', value: ''),
        AppSettingsCompanion.insert(key: 'printer_port', value: ''),
        AppSettingsCompanion.insert(key: 'currency', value: 'EGP'),
      ]);
      b.insertAll(barcodeCounters, [
        BarcodeCountersCompanion.insert(prefix: '100'),
        BarcodeCountersCompanion.insert(prefix: '200'),
      ]);
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(join(dbFolder.path, 'superpos.db'));

    // Run SQLite on a BACKGROUND isolate so no query — however heavy or however
    // many years of data accumulate — ever blocks/freezes the UI thread.
    return NativeDatabase.createInBackground(file);
  });
}
