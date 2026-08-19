import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/services/inventory_service.dart';

import '../database.dart';

/// One item the cashier selected to return.
class ReturnLineInput {
  final int invoiceLineId;
  final int productId;
  final int qtyUnits;
  final int qtyGrams;
  final int unitPricePiastres;
  final int lineValuePiastres;
  final bool isWeight;

  const ReturnLineInput({
    required this.invoiceLineId,
    required this.productId,
    required this.qtyUnits,
    required this.qtyGrams,
    required this.unitPricePiastres,
    required this.lineValuePiastres,
    required this.isWeight,
  });
}

/// One matching invoice for the return-dialog live search dropdown.
/// Read-only projection — does not affect any return business logic.
class InvoiceSearchResult {
  final int id;
  final int number;
  final DateTime createdAt;
  final int totalPiastres;
  final String paymentMethod; // 'cash' | 'card' | '' (unknown)
  final String returnStatus; // none | partial | fully_returned
  final String cashierName;
  final int lineCount;

  const InvoiceSearchResult({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.totalPiastres,
    required this.paymentMethod,
    required this.returnStatus,
    required this.cashierName,
    required this.lineCount,
  });

  /// What to show as the invoice "#": the real number when set, else the id
  /// (older invoices were created before sequential numbering, number == 0).
  int get displayNumber => number > 0 ? number : id;
}

/// Summary of one already-returned line for an invoice.
/// Used to compute remaining returnable qty per line.
class AlreadyReturnedQty {
  final int invoiceLineId;
  final int qtyUnits;
  final int qtyGrams;

  const AlreadyReturnedQty({
    required this.invoiceLineId,
    required this.qtyUnits,
    required this.qtyGrams,
  });
}

class ReturnsDao {
  final AppDatabase _db;
  final InventoryService _inventoryService;

  ReturnsDao(this._db) : _inventoryService = InventoryService(_db);

  // ── Read-only queries ──────────────────────────────────────────────────────

  Future<Invoice?> findInvoiceById(int id) => (_db.select(
    _db.invoices,
  )..where((i) => i.id.equals(id))).getSingleOrNull();

  Future<Invoice?> findInvoiceByBarcode(String barcode) => (_db.select(
    _db.invoices,
  )..where((i) => i.barcode.equals(barcode))).getSingleOrNull();

  Future<Invoice?> findInvoiceByNumber(int number) =>
      (_db.select(_db.invoices)
            ..where((i) => i.number.equals(number))
            ..orderBy([
              (i) => OrderingTerm(expression: i.id, mode: OrderingMode.desc),
            ])
            ..limit(1))
          .getSingleOrNull();

  /// Live-search invoices for the return dialog dropdown. Matches the typed
  /// text against the invoice number, the internal id, or the printed barcode.
  /// Returns the most recent [limit] matches, each enriched with line count,
  /// cashier name and payment method. READ-ONLY — no writes, no logic change.
  Future<List<InvoiceSearchResult>> searchInvoices(
    String query, {
    int limit = 5,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final like = '%$q%';

    final invoices =
        await (_db.select(_db.invoices)
              ..where(
                (i) =>
                    i.number.cast<String>().like(like) |
                    i.id.cast<String>().like(like) |
                    i.barcode.like(like),
              )
              ..orderBy([
                (i) => OrderingTerm(
                  expression: i.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(limit))
            .get();
    if (invoices.isEmpty) return const [];

    final invoiceIds = invoices.map((i) => i.id).toList();
    final cashierIds = invoices.map((i) => i.cashierId).toSet().toList();

    // Line counts per invoice (batched).
    final lineRows = await (_db.select(
      _db.invoiceLines,
    )..where((l) => l.invoiceId.isIn(invoiceIds))).get();
    final lineCount = <int, int>{};
    for (final l in lineRows) {
      lineCount[l.invoiceId] = (lineCount[l.invoiceId] ?? 0) + 1;
    }

    // Cashier names (batched).
    final users = await (_db.select(
      _db.users,
    )..where((u) => u.id.isIn(cashierIds))).get();
    final userName = {for (final u in users) u.id: u.name};

    // Payment method — first payment row per invoice (batched).
    final pays = await (_db.select(
      _db.payments,
    )..where((p) => p.invoiceId.isIn(invoiceIds))).get();
    final payMethod = <int, String>{};
    for (final p in pays) {
      payMethod.putIfAbsent(p.invoiceId, () => p.method);
    }

    return invoices
        .map(
          (i) => InvoiceSearchResult(
            id: i.id,
            number: i.number,
            createdAt: i.createdAt,
            totalPiastres: i.total,
            paymentMethod: payMethod[i.id] ?? '',
            returnStatus: i.returnStatus,
            cashierName: userName[i.cashierId] ?? '',
            lineCount: lineCount[i.id] ?? 0,
          ),
        )
        .toList();
  }

  Future<List<InvoiceLine>> linesFor(int invoiceId) => (_db.select(
    _db.invoiceLines,
  )..where((l) => l.invoiceId.equals(invoiceId))).get();

  /// Per-invoice-line, sum of qty already returned across previous return_items.
  Future<List<AlreadyReturnedQty>> alreadyReturnedFor(int invoiceId) async {
    final returns = await (_db.select(
      _db.returns,
    )..where((r) => r.invoiceId.equals(invoiceId))).get();
    if (returns.isEmpty) return const [];
    final returnIds = returns.map((r) => r.id).toList();

    final items = await (_db.select(
      _db.returnItems,
    )..where((ri) => ri.returnId.isIn(returnIds))).get();

    final byLine = <int, AlreadyReturnedQty>{};
    for (final it in items) {
      final cur = byLine[it.invoiceLineId];
      byLine[it.invoiceLineId] = AlreadyReturnedQty(
        invoiceLineId: it.invoiceLineId,
        qtyUnits: (cur?.qtyUnits ?? 0) + (it.qtyUnits ?? 0),
        qtyGrams: (cur?.qtyGrams ?? 0) + (it.qtyGrams ?? 0),
      );
    }
    return byLine.values.toList();
  }

  Future<List<Return>> listAll({int limit = 100}) =>
      (_db.select(_db.returns)
            ..orderBy([
              (r) => OrderingTerm(
                expression: r.createdAt,
                mode: OrderingMode.desc,
              ),
            ])
            ..limit(limit))
          .get();

  Future<List<ReturnItem>> itemsForReturn(int returnId) => (_db.select(
    _db.returnItems,
  )..where((ri) => ri.returnId.equals(returnId))).get();

  // ── Atomic write ───────────────────────────────────────────────────────────

  /// Returns the new `returns.id` on success. Throws on failure.
  /// All writes (returns row, return_items rows, stock balance updates,
  /// stock_movements rows, invoice.returnStatus update) happen in one
  /// Drift transaction; any failure rolls all of it back.
  Future<int> createReturn({
    required int invoiceId,
    required int cashierId,
    required int shiftId,
    required String reason,
    required List<ReturnLineInput> items,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Cannot create return with no items');
    }
    final totalValue = items.fold<int>(0, (s, it) => s + it.lineValuePiastres);

    return _db.transaction(() async {
      final returnId = await _db
          .into(_db.returns)
          .insert(
            ReturnsCompanion.insert(
              invoiceId: invoiceId,
              cashierId: cashierId,
              shiftId: shiftId,
              reason: reason,
              totalValuePiastres: totalValue,
            ),
          );

      for (final it in items) {
        await _db
            .into(_db.returnItems)
            .insert(
              ReturnItemsCompanion.insert(
                returnId: returnId,
                productId: it.productId,
                invoiceLineId: it.invoiceLineId,
                qtyUnits: Value<int?>(it.isWeight ? null : it.qtyUnits),
                qtyGrams: Value<int?>(it.isWeight ? it.qtyGrams : null),
                unitPricePiastres: it.unitPricePiastres,
                lineValuePiastres: it.lineValuePiastres,
              ),
            );

        await _inventoryService.returnProductWithinTx(
          it.productId,
          cashierId,
          invoiceId,
          units: it.isWeight ? 0 : it.qtyUnits,
          grams: it.isWeight ? it.qtyGrams : 0,
        );
      }

      // Update invoice.returnStatus to partial or fully_returned.
      final newStatus = await _computeReturnStatus(invoiceId);
      await (_db.update(_db.invoices)..where((i) => i.id.equals(invoiceId)))
          .write(InvoicesCompanion(returnStatus: Value(newStatus)));

      return returnId;
    });
  }

  Future<String> _computeReturnStatus(int invoiceId) async {
    final lines = await linesFor(invoiceId);
    final returned = await alreadyReturnedFor(invoiceId);
    final returnedMap = {for (final r in returned) r.invoiceLineId: r};

    var allFullyReturned = true;
    var anyReturned = false;
    for (final line in lines) {
      final r = returnedMap[line.id];
      final returnedUnits = r?.qtyUnits ?? 0;
      final returnedGrams = r?.qtyGrams ?? 0;
      if (returnedUnits > 0 || returnedGrams > 0) anyReturned = true;
      if (returnedUnits < line.qtyUnits || returnedGrams < line.qtyGrams) {
        allFullyReturned = false;
      }
    }
    if (allFullyReturned && anyReturned) return 'fully_returned';
    if (anyReturned) return 'partial';
    return 'none';
  }
}
