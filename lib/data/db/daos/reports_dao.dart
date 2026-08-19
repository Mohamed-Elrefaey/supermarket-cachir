import 'package:drift/drift.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';

import '../database.dart';

// ─── View models (report rows) ───────────────────────────────────────────────

class DailySalesRow {
  final DateTime date;
  final int invoiceCount;
  final int cash;
  final int card;
  int get total => cash + card;
  const DailySalesRow({
    required this.date,
    required this.invoiceCount,
    required this.cash,
    required this.card,
  });
}

class SalesTotals {
  final int total;
  final int cash;
  final int card;
  final int invoiceCount;
  const SalesTotals({
    this.total = 0,
    this.cash = 0,
    this.card = 0,
    this.invoiceCount = 0,
  });
  int get avgInvoice => invoiceCount == 0 ? 0 : total ~/ invoiceCount;
}

class HourlySalesRow {
  final int hour; // 0-23
  final int total;
  const HourlySalesRow({required this.hour, required this.total});
}

/// Read-only DAO for the advanced reports. NO writes. Every method filters by
/// a [from, to) half-open range and uses only existing tables.
class ReportsDao {
  final AppDatabase _db;
  ReportsDao(this._db);

  // ── Sales ──────────────────────────────────────────────────────────────────

  /// Epoch seconds — created_at columns are stored as INTEGER unix seconds.
  static int _sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  /// Sales bucketed per (local) day with cash/card split — aggregated in SQL.
  Future<List<DailySalesRow>> salesByDay(DateTime from, DateTime to) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT
        date(i.created_at, 'unixepoch', 'localtime') AS d,
        COUNT(DISTINCT i.id) AS cnt,
        COALESCE(SUM(CASE WHEN p.method = 'cash' THEN p.amount ELSE 0 END), 0)
          + COALESCE(SUM(CASE WHEN p.id IS NULL THEN i.total ELSE 0 END), 0) AS cash,
        COALESCE(SUM(CASE WHEN p.method = 'card' THEN p.amount ELSE 0 END), 0) AS card
      FROM invoices i
      LEFT JOIN payments p ON p.invoice_id = i.id
      WHERE i.created_at >= ? AND i.created_at < ?
      GROUP BY d
      ORDER BY d
      ''',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.invoices, _db.payments},
        )
        .get();

    return rows.map((r) {
      final d = DateTime.parse(r.read<String>('d'));
      return DailySalesRow(
        date: DateTime(d.year, d.month, d.day),
        invoiceCount: r.read<int>('cnt'),
        cash: r.read<int>('cash'),
        card: r.read<int>('card'),
      );
    }).toList();
  }

  Future<SalesTotals> salesTotals(DateTime from, DateTime to) async {
    final rows = await salesByDay(from, to);
    if (rows.isEmpty) return const SalesTotals();
    return SalesTotals(
      total: rows.fold(0, (s, r) => s + r.total),
      cash: rows.fold(0, (s, r) => s + r.cash),
      card: rows.fold(0, (s, r) => s + r.card),
      invoiceCount: rows.fold(0, (s, r) => s + r.invoiceCount),
    );
  }

  /// Sales bucketed by hour-of-day (0-23) for the heatmap / peak detection.
  Future<List<HourlySalesRow>> salesByHour(DateTime from, DateTime to) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT CAST(strftime('%H', i.created_at, 'unixepoch', 'localtime') AS INTEGER) AS h,
             COALESCE(SUM(i.total), 0) AS t
      FROM invoices i
      WHERE i.created_at >= ? AND i.created_at < ?
      GROUP BY h
      ''',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.invoices},
        )
        .get();
    final buckets = List<int>.filled(24, 0);
    for (final r in rows) {
      final h = r.read<int>('h');
      if (h >= 0 && h < 24) buckets[h] = r.read<int>('t');
    }
    return [
      for (var h = 0; h < 24; h++) HourlySalesRow(hour: h, total: buckets[h]),
    ];
  }

  // ── Last-N-days (forecasting inputs) ─────────────────────────────────────────

  Future<List<DailySalesRow>> salesLastNDays(int n) {
    final now = DateTime.now();
    final to = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    final from = to.subtract(Duration(days: n));
    return salesByDay(from, to);
  }

  // ── Internal helpers ─────────────────────────────────────────────────────────

  Future<List<Invoice>> _invoicesIn(DateTime from, DateTime to) =>
      (_db.select(_db.invoices)..where(
            (i) =>
                i.createdAt.isBiggerOrEqualValue(from) &
                i.createdAt.isSmallerThanValue(to),
          ))
          .get();

  Future<List<StockMovement>> _movementsIn(
    DateTime from,
    DateTime to,
    String type,
  ) =>
      (_db.select(_db.stockMovements)..where(
            (m) =>
                m.type.equals(type) &
                m.createdAt.isBiggerOrEqualValue(from) &
                m.createdAt.isSmallerThanValue(to),
          ))
          .get();

  // ── Profit & loss (Tab 2) ────────────────────────────────────────────────────

  Future<ProfitReport> profitLoss(DateTime from, DateTime to) async {
    final f = Variable.withInt(_sec(from));
    final t = Variable.withInt(_sec(to));

    Future<int> scalar(String sql, {List<Variable> vars = const []}) async {
      final row = await _db.customSelect(sql, variables: vars).getSingle();
      return (row.data.values.first as int?) ?? 0;
    }

    final revenue = await scalar(
      'SELECT COALESCE(SUM(total),0) FROM invoices WHERE created_at >= ? AND created_at < ?',
      vars: [f, t],
    );
    // COGS: cost of every sold line, honoring weight vs piece, joined to products.
    // Untracked weight products (tracks_inventory=0) contribute 0 to COGS —
    // there is no inventory cost being consumed when they are sold.
    final cogs = await scalar(
      '''
      SELECT COALESCE(SUM(
        CASE WHEN pr.type='weight' THEN il.qty_grams * pr.cost_price / 1000
             ELSE il.qty_units * pr.cost_price END), 0)
      FROM invoices i
      CROSS JOIN invoice_lines il
      JOIN products pr ON pr.id = il.product_id
      WHERE il.invoice_id = i.id AND i.created_at >= ? AND i.created_at < ?
        AND (pr.type != 'weight' OR pr.tracks_inventory = 1)
      ''',
      vars: [f, t],
    );
    Future<int> movementValue(String type) => scalar(
      '''
          SELECT COALESCE(SUM(
            CASE WHEN pr.type='weight' THEN ABS(m.qty_grams) * pr.cost_price / 1000
                 ELSE ABS(m.qty_units) * pr.cost_price END), 0)
          FROM stock_movements m JOIN products pr ON pr.id = m.product_id
          WHERE m.type = ? AND m.created_at >= ? AND m.created_at < ?
          ''',
      vars: [Variable.withString(type), f, t],
    );
    final wasteValue = await movementValue(StockMovementType.waste.name);
    final damageValue = await movementValue(StockMovementType.damage.name);
    final returnsValue = await scalar(
      'SELECT COALESCE(SUM(total_value_piastres),0) FROM returns WHERE created_at >= ? AND created_at < ?',
      vars: [f, t],
    );

    return ProfitReport(
      revenue: revenue,
      cogs: cogs,
      wasteValue: wasteValue,
      damageValue: damageValue,
      returnsValue: returnsValue,
    );
  }

  /// Per-product revenue/cost/profit over the period (all products with sales).
  Future<List<ProductProfitRow>> productProfits(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT il.product_id AS pid,
             MAX(il.product_name) AS name,
             COALESCE(MAX(pr.type), 'piece_gtin') AS type,
             COALESCE(SUM(il.qty_units), 0) AS units,
             COALESCE(SUM(il.qty_grams), 0) AS grams,
             COALESCE(SUM(il.line_total), 0) AS revenue,
             COALESCE(SUM(CASE WHEN pr.type='weight' AND (pr.tracks_inventory IS NULL OR pr.tracks_inventory=1)
                 THEN il.qty_grams * pr.cost_price / 1000
                 WHEN pr.type='weight' THEN 0
                 ELSE il.qty_units * pr.cost_price END), 0) AS cost
      FROM invoices i
      CROSS JOIN invoice_lines il
      LEFT JOIN products pr ON pr.id = il.product_id
      WHERE il.invoice_id = i.id AND i.created_at >= ? AND i.created_at < ?
      GROUP BY il.product_id
      ''',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.invoiceLines, _db.invoices, _db.products},
        )
        .get();

    final list =
        rows
            .map(
              (r) => ProductProfitRow(
                productId: r.read<int>('pid'),
                name: r.read<String>('name'),
                type: r.read<String>('type'),
                qtyUnits: r.read<int>('units'),
                qtyGrams: r.read<int>('grams'),
                revenue: r.read<int>('revenue'),
                cost: r.read<int>('cost'),
              ),
            )
            .toList()
          ..sort((a, b) => b.profit.compareTo(a.profit));
    return list;
  }

  // ── Products (Tab 3) ─────────────────────────────────────────────────────────

  /// Top/all selling products by quantity, with revenue + share of total.
  Future<List<ProductSalesRow>> productSales(DateTime from, DateTime to) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT il.product_id AS pid,
             MAX(il.product_name) AS name,
             COALESCE(MAX(pr.type), 'piece_gtin') AS type,
             COALESCE(SUM(il.qty_units), 0) AS units,
             COALESCE(SUM(il.qty_grams), 0) AS grams,
             COALESCE(SUM(il.line_total), 0) AS revenue
      FROM invoices i
      CROSS JOIN invoice_lines il
      LEFT JOIN products pr ON pr.id = il.product_id
      WHERE il.invoice_id = i.id AND i.created_at >= ? AND i.created_at < ?
      GROUP BY il.product_id
      ''',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.invoiceLines, _db.invoices, _db.products},
        )
        .get();

    final totalRevenue = rows.fold<int>(
      0,
      (s, r) => s + r.read<int>('revenue'),
    );
    final list = rows.map((r) {
      final revenue = r.read<int>('revenue');
      return ProductSalesRow(
        productId: r.read<int>('pid'),
        name: r.read<String>('name'),
        type: r.read<String>('type'),
        qtyUnits: r.read<int>('units'),
        qtyGrams: r.read<int>('grams'),
        revenue: revenue,
        sharePct: totalRevenue == 0 ? 0 : revenue / totalRevenue * 100,
      );
    }).toList()..sort((a, b) => b.revenue.compareTo(a.revenue));
    return list;
  }

  // ── Inventory (Tab 4) ────────────────────────────────────────────────────────

  Future<InventorySummary> inventorySummary() async {
    final products = await _db.select(_db.products).get();
    final balances = await _db.select(_db.stockBalances).get();
    final pMap = {for (final p in products) p.id: p};

    var value = 0;
    var lowCount = 0;
    var outCount = 0;
    // total stock value = sum over balances of qty*cost (tracked only).
    for (final b in balances) {
      final p = pMap[b.productId];
      if (p == null || !p.tracksInventory) continue;
      value += p.type == 'weight'
          ? (b.quantityGrams * p.costPrice) ~/ 1000
          : b.quantityUnits * p.costPrice;
    }
    // low/out computed per tracked product across all locations.
    final totalByProduct = <int, int>{};
    for (final b in balances) {
      final p = pMap[b.productId];
      if (p == null || !p.tracksInventory) continue;
      final qty = p.type == 'weight' ? b.quantityGrams : b.quantityUnits;
      totalByProduct[b.productId] = (totalByProduct[b.productId] ?? 0) + qty;
    }
    for (final p in products.where((p) => p.isActive && p.tracksInventory)) {
      final qty = totalByProduct[p.id] ?? 0;
      if (qty == 0)
        outCount++;
      else if (p.lowStockThreshold != null && qty <= p.lowStockThreshold!) {
        lowCount++;
      }
    }

    return InventorySummary(
      productCount: products.where((p) => p.isActive).length,
      stockValue: value,
      lowStockCount: lowCount,
      outOfStockCount: outCount,
    );
  }

  /// Returns out-of-stock and low-stock products with per-location quantities.
  Future<StockAlerts> stockAlerts() async {
    final products = await _db.select(_db.products).get();
    final balances = await _db.select(_db.stockBalances).get();

    // Build map: productId → {location → balance}
    final byProduct = <int, Map<String, StockBalance>>{};
    for (final b in balances) {
      byProduct.putIfAbsent(
        b.productId,
        () => <String, StockBalance>{},
      )[b.location] = b;
    }

    final out = <StockAlertRow>[];
    final low = <StockAlertRow>[];

    for (final p in products.where((p) => p.isActive && p.tracksInventory)) {
      final locs = byProduct[p.id] ?? {};
      final mkt = locs[AppConstants.supermarketLocation];
      final stk = locs[AppConstants.stockroomLocation];

      final mktUnits = mkt?.quantityUnits ?? 0;
      final mktGrams = mkt?.quantityGrams ?? 0;
      final stkUnits = stk?.quantityUnits ?? 0;
      final stkGrams = stk?.quantityGrams ?? 0;

      final totalQty = p.type == 'weight'
          ? mktGrams + stkGrams
          : mktUnits + stkUnits;

      final row = StockAlertRow(
        productName: p.nameAr,
        isWeight: p.type == 'weight',
        supermarketUnits: mktUnits,
        supermarketGrams: mktGrams,
        stockroomUnits: stkUnits,
        stockroomGrams: stkGrams,
        threshold: p.lowStockThreshold,
        isOut: totalQty == 0,
      );

      if (totalQty == 0) {
        out.add(row);
      } else if (p.lowStockThreshold != null &&
          totalQty <= p.lowStockThreshold!) {
        low.add(row);
      }
    }

    // Sort alphabetically
    out.sort((a, b) => a.productName.compareTo(b.productName));
    low.sort((a, b) => a.productName.compareTo(b.productName));

    return StockAlerts(outOfStock: out, lowStock: low);
  }

  Future<List<MovementSummaryRow>> movementSummary(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT m.type AS type,
             COUNT(*) AS cnt,
             COALESCE(SUM(CASE WHEN pr.type='weight' THEN m.qty_grams ELSE m.qty_units END), 0) AS qty,
             COALESCE(SUM(CASE WHEN pr.type='weight'
                 THEN ABS(m.qty_grams) * pr.cost_price / 1000
                 ELSE ABS(m.qty_units) * pr.cost_price END), 0) AS value
      FROM stock_movements m
      LEFT JOIN products pr ON pr.id = m.product_id
      WHERE m.created_at >= ? AND m.created_at < ?
      GROUP BY m.type
      ''',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.stockMovements, _db.products},
        )
        .get();
    return rows
        .map(
          (r) => MovementSummaryRow(
            type: r.read<String>('type'),
            count: r.read<int>('cnt'),
            qty: r.read<int>('qty'),
            value: r.read<int>('value'),
          ),
        )
        .toList();
  }

  Future<List<LocationValuationRow>> locationValuations() async {
    final products = await _db.select(_db.products).get();
    final pMap = {for (final p in products) p.id: p};
    final balances = await _db.select(_db.stockBalances).get();

    final acc = <String, LocationValuationRow>{};
    for (final b in balances) {
      final p = pMap[b.productId];
      if (p == null) continue;
      if (!p.tracksInventory) continue; // untracked: no stock value
      final qty = p.type == 'weight' ? b.quantityGrams : b.quantityUnits;
      if (qty == 0) continue;
      final value = p.type == 'weight'
          ? (b.quantityGrams * p.costPrice) ~/ 1000
          : b.quantityUnits * p.costPrice;
      final cur = acc[b.location];
      acc[b.location] = LocationValuationRow(
        location: b.location,
        productCount: (cur?.productCount ?? 0) + 1,
        totalUnits: (cur?.totalUnits ?? 0) + (p.type == 'weight' ? 0 : qty),
        value: (cur?.value ?? 0) + value,
      );
    }
    return acc.values.toList();
  }

  // ── Returns (Tab 6) ──────────────────────────────────────────────────────────

  Future<ReturnsSummary> returnsSummary(DateTime from, DateTime to) async {
    final returns =
        await (_db.select(_db.returns)..where(
              (r) =>
                  r.createdAt.isBiggerOrEqualValue(from) &
                  r.createdAt.isSmallerThanValue(to),
            ))
            .get();
    final totalValue = returns.fold<int>(0, (s, r) => s + r.totalValuePiastres);
    final salesRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(total),0) AS s FROM invoices WHERE created_at >= ? AND created_at < ?',
          variables: [Variable.withInt(_sec(from)), Variable.withInt(_sec(to))],
          readsFrom: {_db.invoices},
        )
        .getSingle();
    final salesTotal = salesRow.read<int>('s');

    // top reason
    final byReason = <String, int>{};
    for (final r in returns) {
      byReason[r.reason] = (byReason[r.reason] ?? 0) + 1;
    }
    String? topReason;
    var topCount = 0;
    byReason.forEach((k, v) {
      if (v > topCount) {
        topCount = v;
        topReason = k;
      }
    });

    return ReturnsSummary(
      count: returns.length,
      totalValue: totalValue,
      ratePct: salesTotal == 0 ? 0 : totalValue / salesTotal * 100,
      topReason: topReason ?? '—',
    );
  }

  Future<List<ReasonCountRow>> returnsByReason(
    DateTime from,
    DateTime to,
  ) async {
    final returns =
        await (_db.select(_db.returns)..where(
              (r) =>
                  r.createdAt.isBiggerOrEqualValue(from) &
                  r.createdAt.isSmallerThanValue(to),
            ))
            .get();
    final acc = <String, ReasonCountRow>{};
    for (final r in returns) {
      final cur = acc[r.reason];
      acc[r.reason] = ReasonCountRow(
        reason: r.reason,
        count: (cur?.count ?? 0) + 1,
        value: (cur?.value ?? 0) + r.totalValuePiastres,
      );
    }
    return acc.values.toList()..sort((a, b) => b.count.compareTo(a.count));
  }

  Future<List<Return>> returnsList(DateTime from, DateTime to) =>
      (_db.select(_db.returns)
            ..where(
              (r) =>
                  r.createdAt.isBiggerOrEqualValue(from) &
                  r.createdAt.isSmallerThanValue(to),
            )
            ..orderBy([
              (r) => OrderingTerm(
                expression: r.createdAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .get();

  // ── Waste & damage (Tab 7) ───────────────────────────────────────────────────

  Future<WasteDamageSummary> wasteDamageSummary(
    DateTime from,
    DateTime to,
  ) async {
    final pr = await profitLoss(from, to); // reuse waste/damage value calc
    return WasteDamageSummary(
      wasteValue: pr.wasteValue,
      damageValue: pr.damageValue,
    );
  }

  /// Damage movements grouped by their `reason` text, with value.
  Future<List<ReasonCountRow>> damageByReason(
    DateTime from,
    DateTime to,
  ) async {
    final products = await _db.select(_db.products).get();
    final pMap = {for (final p in products) p.id: p};
    final damage = await _movementsIn(from, to, StockMovementType.damage.name);

    final acc = <String, ReasonCountRow>{};
    for (final m in damage) {
      final reason = m.reason ?? 'أخرى';
      final p = pMap[m.productId];
      final value = p == null
          ? 0
          : (p.type == 'weight'
                ? (m.qtyGrams.abs() * p.costPrice) ~/ 1000
                : m.qtyUnits.abs() * p.costPrice);
      final cur = acc[reason];
      acc[reason] = ReasonCountRow(
        reason: reason,
        count: (cur?.count ?? 0) + 1,
        value: (cur?.value ?? 0) + value,
      );
    }
    return acc.values.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Combined waste + damage detail rows for the table.
  Future<List<WasteDamageDetailRow>> wasteDamageDetail(
    DateTime from,
    DateTime to,
  ) async {
    final products = await _db.select(_db.products).get();
    final pMap = {for (final p in products) p.id: p};
    final waste = await _movementsIn(from, to, StockMovementType.waste.name);
    final damage = await _movementsIn(from, to, StockMovementType.damage.name);

    WasteDamageDetailRow toRow(StockMovement m, bool isWaste) {
      final p = pMap[m.productId];
      final value = p == null
          ? 0
          : (p.type == 'weight'
                ? (m.qtyGrams.abs() * p.costPrice) ~/ 1000
                : m.qtyUnits.abs() * p.costPrice);
      return WasteDamageDetailRow(
        date: m.createdAt,
        productName: p?.nameAr ?? '#${m.productId}',
        isWeight: p?.type == 'weight',
        kind: isWaste ? 'هالك' : 'تالف',
        location: m.location,
        qtyUnits: m.qtyUnits.abs(),
        qtyGrams: m.qtyGrams.abs(),
        reason: m.reason ?? '—',
        value: value,
      );
    }

    final rows = [
      for (final m in waste) toRow(m, true),
      for (final m in damage) toRow(m, false),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return rows;
  }

  // ── Cashier (Tab 8) ──────────────────────────────────────────────────────────

  Future<List<CashierPerfRow>> cashierPerformance(
    DateTime from,
    DateTime to,
  ) async {
    final invoices = await _invoicesIn(from, to);
    final users = await _db.select(_db.users).get();
    final uMap = {for (final u in users) u.id: u.name};

    final shifts =
        await (_db.select(_db.shifts)..where(
              (s) =>
                  s.openedAt.isBiggerOrEqualValue(from) &
                  s.openedAt.isSmallerThanValue(to),
            ))
            .get();

    // Resolve each shift's display name so invoices can be grouped by the name
    // entered on the shift (falling back to the user record for legacy data).
    final shiftIds = <int>{
      ...invoices.map((i) => i.shiftId),
      ...shifts.map((s) => s.id),
    };
    final shiftRows = shiftIds.isEmpty
        ? <Shift>[]
        : await (_db.select(
            _db.shifts,
          )..where((s) => s.id.isIn(shiftIds.toList()))).get();
    final shiftNameById = {for (final s in shiftRows) s.id: s.cashierName};

    String nameForInvoice(Invoice inv) {
      final sn = shiftNameById[inv.shiftId];
      if (sn != null && sn.isNotEmpty) return sn;
      return uMap[inv.cashierId] ?? '#${inv.cashierId}';
    }

    String nameForShift(Shift s) => s.cashierName.isNotEmpty
        ? s.cashierName
        : (uMap[s.cashierId] ?? '#${s.cashierId}');

    // Group by cashier NAME so different cashiers show as separate rows.
    final acc = <String, CashierPerfRow>{};
    for (final inv in invoices) {
      final key = nameForInvoice(inv);
      final cur = acc[key];
      acc[key] = CashierPerfRow(
        cashierId: inv.cashierId,
        name: key,
        invoiceCount: (cur?.invoiceCount ?? 0) + 1,
        totalSales: (cur?.totalSales ?? 0) + inv.total,
        variance: cur?.variance ?? 0,
      );
    }
    // add shift variance per cashier (closed shifts only)
    for (final s in shifts) {
      if (s.variance == null) continue;
      final key = nameForShift(s);
      final cur = acc[key];
      acc[key] =
          (cur ??
                  CashierPerfRow(
                    cashierId: s.cashierId,
                    name: key,
                    invoiceCount: 0,
                    totalSales: 0,
                    variance: 0,
                  ))
              .copyWith(varianceDelta: s.variance!);
    }
    return acc.values.toList()
      ..sort((a, b) => b.totalSales.compareTo(a.totalSales));
  }
}

// ─── Extra view models ───────────────────────────────────────────────────────

class ProfitReport {
  final int revenue, cogs, wasteValue, damageValue, returnsValue;
  const ProfitReport({
    this.revenue = 0,
    this.cogs = 0,
    this.wasteValue = 0,
    this.damageValue = 0,
    this.returnsValue = 0,
  });
  int get grossProfit => revenue - cogs;
  int get netProfit => grossProfit - wasteValue - damageValue - returnsValue;
  double get grossMargin => revenue == 0 ? 0 : grossProfit / revenue * 100;
  double get netMargin => revenue == 0 ? 0 : netProfit / revenue * 100;
}

class ProductProfitRow {
  final int productId;
  final String name;
  final String type;
  final int qtyUnits, qtyGrams, revenue, cost;
  const ProductProfitRow({
    required this.productId,
    required this.name,
    required this.type,
    required this.qtyUnits,
    required this.qtyGrams,
    required this.revenue,
    required this.cost,
  });
  bool get isWeight => type == 'weight';
  int get profit => revenue - cost;
  double get margin => revenue == 0 ? 0 : profit / revenue * 100;
  String get qtyLabel => isWeight
      ? '${(qtyGrams / 1000).toStringAsFixed(3)} كجم'
      : '$qtyUnits قطعة';
}

class ProductSalesRow {
  final int productId;
  final String name;
  final String type;
  final int qtyUnits, qtyGrams, revenue;
  final double sharePct;
  const ProductSalesRow({
    required this.productId,
    required this.name,
    required this.type,
    required this.qtyUnits,
    required this.qtyGrams,
    required this.revenue,
    required this.sharePct,
  });
  bool get isWeight => type == 'weight';
  int get numericQty => isWeight ? qtyGrams : qtyUnits;
  String get qtyLabel => isWeight
      ? '${(qtyGrams / 1000).toStringAsFixed(3)} كجم'
      : '$qtyUnits قطعة';
  ProductSalesRow copyWith({double? sharePct}) => ProductSalesRow(
    productId: productId,
    name: name,
    type: type,
    qtyUnits: qtyUnits,
    qtyGrams: qtyGrams,
    revenue: revenue,
    sharePct: sharePct ?? this.sharePct,
  );
}

class InventorySummary {
  final int productCount, stockValue, lowStockCount, outOfStockCount;
  const InventorySummary({
    this.productCount = 0,
    this.stockValue = 0,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
  });
}

class MovementSummaryRow {
  final String type;
  final int count, qty, value;
  const MovementSummaryRow({
    required this.type,
    required this.count,
    required this.qty,
    required this.value,
  });
}

class LocationValuationRow {
  final String location;
  final int productCount, totalUnits, value;
  const LocationValuationRow({
    required this.location,
    required this.productCount,
    required this.totalUnits,
    required this.value,
  });
}

class ReturnsSummary {
  final int count, totalValue;
  final double ratePct;
  final String topReason;
  const ReturnsSummary({
    this.count = 0,
    this.totalValue = 0,
    this.ratePct = 0,
    this.topReason = '—',
  });
}

class ReasonCountRow {
  final String reason;
  final int count, value;
  const ReasonCountRow({
    required this.reason,
    required this.count,
    required this.value,
  });
}

class WasteDamageSummary {
  final int wasteValue, damageValue;
  const WasteDamageSummary({this.wasteValue = 0, this.damageValue = 0});
  int get totalLoss => wasteValue + damageValue;
}

class WasteDamageDetailRow {
  final DateTime date;
  final String productName, kind, location, reason;
  final bool isWeight;
  final int qtyUnits, qtyGrams, value;
  const WasteDamageDetailRow({
    required this.date,
    required this.productName,
    required this.kind,
    required this.location,
    required this.reason,
    required this.isWeight,
    required this.qtyUnits,
    required this.qtyGrams,
    required this.value,
  });
  String get qtyLabel => isWeight
      ? '${(qtyGrams / 1000).toStringAsFixed(3)} كجم'
      : '$qtyUnits قطعة';
}

// ── Stock alert rows ─────────────────────────────────────────────────────────

class StockAlertRow {
  final String productName;
  final bool isWeight;
  final int supermarketUnits, supermarketGrams;
  final int stockroomUnits, stockroomGrams;
  final int? threshold;
  final bool isOut;

  const StockAlertRow({
    required this.productName,
    required this.isWeight,
    required this.supermarketUnits,
    required this.supermarketGrams,
    required this.stockroomUnits,
    required this.stockroomGrams,
    this.threshold,
    required this.isOut,
  });

  String get supermarketLabel => isWeight
      ? '${(supermarketGrams / 1000).toStringAsFixed(2)} كجم'
      : '$supermarketUnits قطعة';

  String get stockroomLabel => isWeight
      ? '${(stockroomGrams / 1000).toStringAsFixed(2)} كجم'
      : '$stockroomUnits قطعة';
}

class StockAlerts {
  final List<StockAlertRow> outOfStock;
  final List<StockAlertRow> lowStock;
  const StockAlerts({this.outOfStock = const [], this.lowStock = const []});
}

// ── CashierPerfRow ────────────────────────────────────────────────────────────

class CashierPerfRow {
  final int cashierId;
  final String name;
  final int invoiceCount, totalSales, variance;
  const CashierPerfRow({
    required this.cashierId,
    required this.name,
    required this.invoiceCount,
    required this.totalSales,
    required this.variance,
  });
  int get avgInvoice => invoiceCount == 0 ? 0 : totalSales ~/ invoiceCount;
  CashierPerfRow copyWith({int? varianceDelta}) => CashierPerfRow(
    cashierId: cashierId,
    name: name,
    invoiceCount: invoiceCount,
    totalSales: totalSales,
    variance: variance + (varianceDelta ?? 0),
  );
}
