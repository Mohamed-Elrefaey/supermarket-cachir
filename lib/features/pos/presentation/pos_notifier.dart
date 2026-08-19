import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/daos/stock_dao.dart';
import 'package:pos_supermarket/data/db/daos/movement_dao.dart';
import 'package:pos_supermarket/data/db/daos/batch_dao.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class CartItem {
  final Product product;
  int qtyUnits;
  int qtyGrams;

  /// Unique per cart line. Lets weight products appear as separate lines even
  /// when they're the same product (each scale entry = its own line).
  final int lineId;

  static int _seq = 0;

  CartItem({
    required this.product,
    this.qtyUnits = 1,
    this.qtyGrams = 0,
    int? lineId,
  }) : lineId = lineId ?? (++_seq);

  int get lineTotal =>
      (qtyUnits * product.sellPrice) +
      (product.type == 'weight' ? (qtyGrams * product.sellPrice ~/ 1000) : 0);
}

class CheckoutResult {
  final int? invoiceId;
  final String? barcode;
  final int? invoiceNumber;
  final String? error;
  const CheckoutResult({
    this.invoiceId,
    this.barcode,
    this.invoiceNumber,
    this.error,
  });
  bool get isSuccess => error == null && invoiceId != null;
}

class PosState {
  final List<CartItem> items;
  final int subtotal;
  final int tax;
  final int discount;
  final int total;
  final Shift? activeShift;
  final bool isProcessing;

  const PosState({
    this.items = const [],
    this.subtotal = 0,
    this.tax = 0,
    this.discount = 0,
    this.total = 0,
    this.activeShift,
    this.isProcessing = false,
  });
}

class PosNotifier extends StateNotifier<PosState> {
  final AppDatabase _db;
  final StockDao _stockDao;
  final MovementDao _movementDao;
  final BatchDao _batchDao;

  PosNotifier(this._db)
    : _stockDao = StockDao(_db),
      _movementDao = MovementDao(_db),
      _batchDao = BatchDao(_db),
      super(const PosState());

  void _recalc() {
    final subtotal = state.items.fold(0, (s, i) => s + i.lineTotal);
    // Never let the discount exceed the subtotal (total floors at 0).
    final discount = state.discount.clamp(0, subtotal);
    state = PosState(
      items: state.items,
      subtotal: subtotal,
      tax: 0,
      discount: discount,
      total: subtotal - discount,
      activeShift: state.activeShift,
    );
  }

  Future<String?> loadActiveShift(int cashierId) async {
    final shifts =
        await (_db.select(_db.shifts)..where(
              (s) => s.cashierId.equals(cashierId) & s.status.equals('open'),
            ))
            .get();
    if (shifts.isNotEmpty) {
      state = PosState(activeShift: shifts.first);
      return null;
    }
    return 'لا توجد وردية مفتوحة';
  }

  Future<String?> openShift(
    int cashierId, {
    int openingFloat = 0,
    String cashierName = '',
  }) async {
    try {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      final todayShifts =
          await (_db.select(_db.shifts)..where(
                (s) =>
                    s.openedAt.isBiggerThanValue(todayStart) &
                    s.openedAt.isSmallerThanValue(todayEnd),
              ))
              .get();
      final shiftNumber = todayShifts.length + 1;

      await _db
          .into(_db.shifts)
          .insert(
            ShiftsCompanion.insert(
              cashierId: cashierId,
              cashierName: Value(cashierName),
              openingFloat: Value(openingFloat),
              shiftNumber: Value(shiftNumber),
            ),
          );
      final shifts =
          await (_db.select(_db.shifts)..where(
                (s) => s.cashierId.equals(cashierId) & s.status.equals('open'),
              ))
              .get();
      if (shifts.isNotEmpty) {
        state = PosState(activeShift: shifts.first);
      }
      return null;
    } catch (e) {
      return 'فشل فتح الوردية: $e';
    }
  }

  Future<String?> closeShift(int declaredCash) async {
    final shift = state.activeShift;
    if (shift == null) return 'لا توجد وردية مفتوحة';

    try {
      final invoices = await (_db.select(
        _db.invoices,
      )..where((i) => i.shiftId.equals(shift.id))).get();
      final salesTotal = invoices.fold<int>(0, (s, i) => s + i.total);

      final drawerReceipts =
          await (_db.select(_db.goodsReceipts)..where(
                (r) =>
                    r.fromDrawer.equals(true) &
                    r.createdAt.isBiggerThanValue(shift.openedAt),
              ))
              .get();
      final drawerDeductions = drawerReceipts.fold<int>(
        0,
        (s, r) => s + r.totalCost,
      );

      final expectedCash = shift.openingFloat + salesTotal - drawerDeductions;
      final variance = declaredCash - expectedCash;

      await (_db.update(_db.shifts)..where((s) => s.id.equals(shift.id))).write(
        ShiftsCompanion(
          closedAt: Value(DateTime.now()),
          declaredCash: Value(declaredCash),
          expectedCash: Value(expectedCash),
          variance: Value(variance),
          status: Value('closed'),
        ),
      );

      state = const PosState();
      return null;
    } catch (e) {
      return 'فشل إغلاق الوردية: $e';
    }
  }

  void addItem(Product product) {
    final idx = state.items.indexWhere((i) => i.product.id == product.id);
    if (idx != -1) {
      final old = state.items[idx];
      final updated = [...state.items];
      updated[idx] = CartItem(
        product: old.product,
        qtyUnits: old.qtyUnits + 1,
        qtyGrams: old.qtyGrams,
        lineId: old.lineId, // keep the same line on merge
      );
      state = PosState(items: updated, activeShift: state.activeShift);
    } else {
      state = PosState(
        items: [
          ...state.items,
          CartItem(product: product),
        ],
        activeShift: state.activeShift,
      );
    }
    _recalc();
  }

  /// Adds a weight-product line. Each call is ALWAYS a new, separate line —
  /// weighing جبنة 500g then 250g shows two lines, not a merged 750g.
  void addWeightItem(Product product, int grams) {
    if (grams <= 0) return;
    state = PosState(
      items: [
        ...state.items,
        CartItem(product: product, qtyUnits: 0, qtyGrams: grams),
      ],
      activeShift: state.activeShift,
    );
    _recalc();
  }

  void updateQty(int productId, int qty) {
    state = PosState(
      items: state.items.map((i) {
        if (i.product.id == productId) {
          i.qtyUnits = qty;
        }
        return i;
      }).toList(),
      activeShift: state.activeShift,
    );
    _recalc();
  }

  void removeItem(int productId) {
    state = PosState(
      items: state.items.where((i) => i.product.id != productId).toList(),
      activeShift: state.activeShift,
    );
    _recalc();
  }

  /// Removes a single cart line by its unique [lineId] (needed for weight
  /// products where the same product can appear on multiple lines).
  void removeLine(int lineId) {
    state = PosState(
      items: state.items.where((i) => i.lineId != lineId).toList(),
      activeShift: state.activeShift,
    );
    _recalc();
  }

  void clearCart() {
    state = PosState(activeShift: state.activeShift);
  }

  /// Replace the current cart with [items] (used to resume a held order).
  void loadCart(List<CartItem> items) {
    state = PosState(items: items, activeShift: state.activeShift);
    _recalc();
  }

  void setDiscount(int discount) {
    // Cap at the subtotal so the invoice total can't go below zero.
    final capped = discount.clamp(0, state.subtotal + state.tax);
    state = PosState(
      items: state.items,
      subtotal: state.subtotal,
      tax: state.tax,
      discount: capped,
      total: state.subtotal + state.tax - capped,
      activeShift: state.activeShift,
    );
  }

  Future<CheckoutResult> checkout({
    required int cashierId,
    required String paymentMethod,
    int amountReceived = 0,
  }) async {
    final shift = state.activeShift;
    if (shift == null)
      return const CheckoutResult(error: 'لا توجد وردية مفتوحة');
    if (state.items.isEmpty) return const CheckoutResult(error: 'السلة فارغة');
    if (state.total <= 0) return const CheckoutResult(error: 'المبلغ غير صحيح');

    // No hard pre-flight block: selling a product with zero supermarket stock
    // is allowed. The deduction below takes what it can from the supermarket
    // and pulls any shortfall from the stockroom (letting the stockroom go
    // negative only if both locations are empty — an intentional "sell
    // anyway" outcome the cashier already confirmed, or that stock-warnings
    // being disabled permits).
    try {
      int newInvoiceId = 0;
      final barcode = _generateBarcode();
      final nextNumber = await _invoiceNumberForShift(shift.id);
      await _db.transaction(() async {
        final invoiceId = await _db
            .into(_db.invoices)
            .insert(
              InvoicesCompanion.insert(
                shiftId: shift.id,
                cashierId: cashierId,
                subtotal: state.subtotal,
                discount: Value(state.discount),
                total: state.total,
                barcode: Value(barcode),
                number: Value(nextNumber),
              ),
            );

        for (final item in state.items) {
          await _db
              .into(_db.invoiceLines)
              .insert(
                InvoiceLinesCompanion.insert(
                  invoiceId: invoiceId,
                  productId: item.product.id,
                  productName: item.product.nameAr,
                  qtyUnits: Value(item.qtyUnits),
                  qtyGrams: Value(item.qtyGrams),
                  unitPrice: item.product.sellPrice,
                  lineTotal: item.lineTotal,
                ),
              );

          // Untracked weight products: sale recorded on the invoice line above
          // but no stock balance touched and no stock_movements row written.
          final isUntracked =
              item.product.type == 'weight' && !item.product.tracksInventory;
          if (!isUntracked) {
            await _deductStock(
              productId: item.product.id,
              needUnits: item.qtyUnits,
              needGrams: item.qtyGrams,
              invoiceId: invoiceId,
              cashierId: cashierId,
            );
          }
        }

        final change = (amountReceived - state.total).clamp(0, amountReceived);
        await _db
            .into(_db.payments)
            .insert(
              PaymentsCompanion.insert(
                invoiceId: invoiceId,
                method: paymentMethod,
                amount: state.total,
                changeGiven: Value(change),
              ),
            );
        newInvoiceId = invoiceId;
      });

      clearCart();
      return CheckoutResult(
        invoiceId: newInvoiceId,
        barcode: barcode,
        invoiceNumber: nextNumber,
      );
    } catch (e) {
      return CheckoutResult(error: 'فشل إتمام البيع: $e');
    }
  }

  /// Deducts a sold quantity from stock, taking as much as possible from the
  /// supermarket shelf first and pulling the remainder from the stockroom.
  /// If both are empty the shortfall is still deducted from the stockroom,
  /// letting that balance go negative (an explicit "sell anyway" outcome).
  /// A separate sale movement is logged for each location actually touched.
  Future<void> _deductStock({
    required int productId,
    required int needUnits,
    required int needGrams,
    required int invoiceId,
    required int cashierId,
  }) async {
    final smBal = await _stockDao.getBalance(
      productId,
      AppConstants.supermarketLocation,
    );
    final smUnits = smBal?.quantityUnits ?? 0;
    final smGrams = smBal?.quantityGrams ?? 0;

    // Take from the supermarket only what it actually has (never below 0 here).
    final fromSmUnits = needUnits <= smUnits
        ? needUnits
        : (smUnits > 0 ? smUnits : 0);
    final fromSmGrams = needGrams <= smGrams
        ? needGrams
        : (smGrams > 0 ? smGrams : 0);
    final remUnits = needUnits - fromSmUnits;
    final remGrams = needGrams - fromSmGrams;

    if (fromSmUnits != 0 || fromSmGrams != 0) {
      await _stockDao.upsertBalance(
        productId,
        AppConstants.supermarketLocation,
        unitsDelta: -fromSmUnits,
        gramsDelta: -fromSmGrams,
      );
      await _movementDao.insert(
        StockMovementsCompanion.insert(
          productId: productId,
          location: AppConstants.supermarketLocation,
          type: StockMovementType.sale.name,
          qtyUnits: Value(-fromSmUnits),
          qtyGrams: Value(-fromSmGrams),
          refInvoiceId: Value<int?>(invoiceId),
          createdBy: cashierId,
        ),
      );
    }

    // Remainder comes from the stockroom (may drive it negative if empty).
    if (remUnits != 0 || remGrams != 0) {
      await _stockDao.upsertBalance(
        productId,
        AppConstants.stockroomLocation,
        unitsDelta: -remUnits,
        gramsDelta: -remGrams,
      );
      await _movementDao.insert(
        StockMovementsCompanion.insert(
          productId: productId,
          location: AppConstants.stockroomLocation,
          type: StockMovementType.sale.name,
          qtyUnits: Value(-remUnits),
          qtyGrams: Value(-remGrams),
          refInvoiceId: Value<int?>(invoiceId),
          createdBy: cashierId,
        ),
      );
    }

    // Consume expiry batches earliest-first so the "قارب الانتهاء" ledger
    // stays in step with what actually sold (no-op if this product has none).
    await _batchDao.consumeFifo(productId, units: needUnits, grams: needGrams);
  }

  Future<int> _invoiceNumberForShift(int shiftId) async {
    final max = await _db
        .customSelect(
          'SELECT COALESCE(MAX("number"), 0) AS m FROM invoices WHERE shift_id = ?',
          variables: [Variable(shiftId)],
        )
        .getSingle();
    return (max.data['m'] as int) + 1;
  }

  String _generateBarcode() {
    final random = Random();
    final ts = (DateTime.now().millisecondsSinceEpoch % 100000)
        .toString()
        .padLeft(5, '0');
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = List.generate(
      5,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    return '$ts$rand';
  }
}

final posProvider = StateNotifierProvider<PosNotifier, PosState>((ref) {
  return PosNotifier(ref.watch(databaseProvider));
});
