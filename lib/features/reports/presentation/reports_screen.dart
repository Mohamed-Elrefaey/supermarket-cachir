import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/printing/report_receipt_widget.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/velocity_top_bar.dart';
import 'package:pos_supermarket/data/db/daos/reports_dao.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';
import 'package:pos_supermarket/features/reports/services/report_export_service.dart';
import 'package:pos_supermarket/features/reports/tabs/inventory_report_tab.dart';
import 'package:pos_supermarket/features/reports/tabs/products_tab.dart';
import 'package:pos_supermarket/features/reports/tabs/profit_tab.dart';
import 'package:pos_supermarket/features/reports/tabs/returns_report_tab.dart';
import 'package:pos_supermarket/features/reports/tabs/sales_tab.dart';
import 'package:pos_supermarket/features/reports/tabs/waste_tab.dart';
import 'package:pos_supermarket/features/reports/widgets/time_period_selector.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';
import 'package:pos_supermarket/features/shift/presentation/shift_screen.dart';

/// Advanced reports hub. 7 tabs sharing a single time-period selector.
/// Tab 1 (المبيعات) is the fully-built reference; the rest are wired into the
/// same shell and being filled in one by one against the same shared infra.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  static const _labels = [
    'المبيعات',
    'الأرباح',
    'المنتجات',
    'المخزون',
    'الورديات',
    'المرتجعات',
    'الهالك والتالف',
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _labels.length, vsync: this);
    _tab.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: Column(
        children: [
          VelocityTopBar(
            title: 'التقارير والتحليلات',
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _labels.length,
                  itemBuilder: (_, i) => _TabItem(
                    label: _labels[i],
                    isActive: _tab.index == i,
                    onTap: () => _tab.animateTo(i),
                  ),
                ),
              ),
            ),
          ),
          // Shared period bar (hidden on the Shifts tab which has its own UI).
          if (_tab.index != 4)
            TimePeriodSelector(
              onExportExcel: _excelFns[_tab.index],
              onPrint: _printFns[_tab.index],
            ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: const [
                SalesTab(),
                ProfitTab(),
                ProductsTab(),
                InventoryReportTab(),
                ShiftScreen(),
                ReturnsReportTab(),
                WasteTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Maps: tab index → export/print function ─────────────────────────────

  List<Future<void> Function()?> get _excelFns => [
    _exportSalesExcel, // 0 – المبيعات
    _exportProfitExcel, // 1 – الأرباح
    _exportProductsExcel, // 2 – المنتجات
    _exportInventoryExcel, // 3 – المخزون
    null, // 4 – الورديات (skip)
    _exportReturnsExcel, // 5 – المرتجعات
    _exportWasteExcel, // 6 – الهالك
  ];

  // All tabs share the same comprehensive print
  List<Future<void> Function()?> get _printFns => [
    _printComprehensive, // 0
    _printComprehensive, // 1
    _printComprehensive, // 2
    _printComprehensive, // 3
    null, // 4 – الورديات
    _printComprehensive, // 5
    _printComprehensive, // 6
  ];

  String get _storeName => ref.read(settingsProvider).storeName.isNotEmpty
      ? ref.read(settingsProvider).storeName
      : 'المتجر';

  String _periodLabel() {
    final p = ref.read(reportPeriodProvider);
    final fmt = DateFormat('yyyy/MM/dd');
    return '${fmt.format(p.from)} – ${fmt.format(p.to.subtract(const Duration(days: 1)))}';
  }

  String _periodFileName() {
    final p = ref.read(reportPeriodProvider);
    final fmt = DateFormat('yyyy-MM-dd');
    return '${fmt.format(p.from)}_${fmt.format(p.to.subtract(const Duration(days: 1)))}';
  }

  // ── Shared helpers ───────────────────────────────────────────────────────

  Future<void> _doExport(String name, List<ReportTable> tables) async {
    final path = await ReportExportService().exportToExcel(
      fileName: name,
      tables: tables,
    );
    if (!mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حفظ: $path'),
          backgroundColor: VelocityColors.secondary,
        ),
      );
    }
  }

  Future<void> _doPrint(
    String tabTitle,
    List<ReportReceiptSection> sections,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final data = ReportReceiptData(
      storeName: _storeName,
      reportTitle: tabTitle,
      period: _periodLabel(),
      sections: sections,
      printedAt: DateTime.now(),
    );
    if (!mounted) return;
    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printReportAsImage(context, printerName, data);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '✓ تم إرسال التقرير للطباعة'),
        backgroundColor: err != null ? Colors.orange : VelocityColors.secondary,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 0 – المبيعات
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildSalesTables() {
    final days = ref
        .read(salesByDayProvider)
        .maybeWhen(data: (d) => d, orElse: () => const <DailySalesRow>[]);
    final totals = ref
        .read(salesTotalsProvider)
        .maybeWhen(data: (t) => t, orElse: () => const SalesTotals());
    return [
      ReportTable(
        sheetName: 'الملخص',
        headers: const ['المؤشر', 'القيمة'],
        rows: [
          ['إجمالي المبيعات', MoneyUtils.format(totals.total)],
          ['عدد الفواتير', '${totals.invoiceCount}'],
          ['متوسط الفاتورة', MoneyUtils.format(totals.avgInvoice)],
          ['نقدي', MoneyUtils.format(totals.cash)],
        ],
      ),
      ReportTable(
        sheetName: 'المبيعات اليومية',
        headers: const ['التاريخ', 'عدد الفواتير', 'نقدي', 'الإجمالي'],
        rows: days
            .map(
              (d) => [
                DateFormat('yyyy/MM/dd').format(d.date),
                '${d.invoiceCount}',
                MoneyUtils.format(d.cash),
                MoneyUtils.format(d.total),
              ],
            )
            .toList(),
      ),
    ];
  }

  Future<void> _exportSalesExcel() =>
      _doExport('تقرير_المبيعات_${_periodFileName()}', _buildSalesTables());

  /// Comprehensive thermal print covering Sales + Profit + Returns + Waste.
  /// Called by ALL tabs' print buttons.
  Future<void> _printComprehensive() async {
    // Await each provider's future directly so we always get real data,
    // even if the corresponding tab hasn't been opened yet.
    final totals = await ref.read(salesTotalsProvider.future);
    final pl = await ref.read(profitLossProvider.future);
    final topProducts = await ref.read(productProfitsProvider.future);
    final returns = await ref.read(returnsSummaryProvider.future);
    final returnsByReason = await ref.read(returnsByReasonProvider.future);
    final waste = await ref.read(wasteDamageSummaryProvider.future);
    final wasteByReason = await ref.read(damageByReasonProvider.future);
    final alerts = await ref.read(stockAlertsProvider.future);

    final sections = <ReportReceiptSection>[
      // 1 – المبيعات
      ReportReceiptSection(
        title: 'ملخص المبيعات',
        rows: [
          ('إجمالي المبيعات', MoneyUtils.format(totals.total)),
          ('عدد الفواتير', '${totals.invoiceCount}'),
          ('متوسط الفاتورة', MoneyUtils.format(totals.avgInvoice)),
          ('نقداً', MoneyUtils.format(totals.cash)),
        ],
      ),

      // 2 – الأرباح
      ReportReceiptSection(
        title: 'الأرباح',
        rows: [
          ('إجمالي الإيرادات', MoneyUtils.format(pl.revenue)),
          ('تكلفة البضاعة', MoneyUtils.format(pl.cogs)),
          ('الربح الإجمالي', MoneyUtils.format(pl.grossProfit)),
          ('هالك وتالف', MoneyUtils.format(pl.wasteValue + pl.damageValue)),
          ('مرتجعات', MoneyUtils.format(pl.returnsValue)),
          ('صافي الربح', MoneyUtils.format(pl.netProfit)),
          ('هامش الربح الإجمالي', '${pl.grossMargin.toStringAsFixed(1)}%'),
          ('هامش الربح الصافي', '${pl.netMargin.toStringAsFixed(1)}%'),
        ],
      ),

      // 3 – أعلى 10 منتجات ربحاً
      if (topProducts.isNotEmpty)
        ReportReceiptSection(
          title: 'أعلى 10 منتجات ربحاً',
          rows: topProducts
              .take(10)
              .map((r) => (r.name, MoneyUtils.format(r.profit)))
              .toList(),
        ),

      // 4 – المرتجعات
      ReportReceiptSection(
        title: 'المرتجعات',
        rows: [
          ('عدد المرتجعات', '${returns.count}'),
          ('إجمالي قيمة المرتجعات', MoneyUtils.format(returns.totalValue)),
          ('معدل الاسترجاع', '${returns.ratePct.toStringAsFixed(1)}%'),
          ...returnsByReason.map(
            (r) => (r.reason, '${r.count}  ${MoneyUtils.format(r.value)}'),
          ),
        ],
      ),

      // 5 – الهالك والتالف
      ReportReceiptSection(
        title: 'الهالك والتالف',
        rows: [
          ('هالك طبيعي', MoneyUtils.format(waste.wasteValue)),
          ('تالف', MoneyUtils.format(waste.damageValue)),
          ('إجمالي الخسائر', MoneyUtils.format(waste.totalLoss)),
          ...wasteByReason.map(
            (r) => (r.reason, '${r.count}  ${MoneyUtils.format(r.value)}'),
          ),
        ],
      ),

      // 6 – منتجات نفدت من المخزون
      if (alerts.outOfStock.isNotEmpty)
        ReportReceiptSection(
          title: 'منتجات نفدت (${alerts.outOfStock.length})',
          rows: alerts.outOfStock
              .map(
                (r) => (
                  r.productName,
                  'ماركت: ${r.supermarketLabel}  مخزن: ${r.stockroomLabel}',
                ),
              )
              .toList(),
        ),

      // 7 – منتجات قاربت على النفاد
      if (alerts.lowStock.isNotEmpty)
        ReportReceiptSection(
          title: 'قاربت على النفاد (${alerts.lowStock.length})',
          rows: alerts.lowStock
              .map(
                (r) => (
                  r.productName,
                  'ماركت: ${r.supermarketLabel}  مخزن: ${r.stockroomLabel}',
                ),
              )
              .toList(),
        ),
    ];

    await _doPrint('التقرير الشامل', sections);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 1 – الأرباح
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildProfitTables() {
    final pl = ref
        .read(profitLossProvider)
        .maybeWhen(data: (p) => p, orElse: () => const ProfitReport());
    final products = ref
        .read(productProfitsProvider)
        .maybeWhen(data: (p) => p, orElse: () => const <ProductProfitRow>[]);
    return [
      ReportTable(
        sheetName: 'ملخص الأرباح',
        headers: const ['المؤشر', 'القيمة'],
        rows: [
          ['إجمالي الإيرادات', MoneyUtils.format(pl.revenue)],
          ['تكلفة البضاعة', MoneyUtils.format(pl.cogs)],
          ['خسائر الهالك', MoneyUtils.format(pl.wasteValue)],
          ['قيمة المرتجعات', MoneyUtils.format(pl.returnsValue)],
          ['صافي الربح', MoneyUtils.format(pl.netProfit)],
          ['هامش الربح الإجمالي', '${pl.grossMargin.toStringAsFixed(1)}%'],
          ['هامش الربح الصافي', '${pl.netMargin.toStringAsFixed(1)}%'],
        ],
      ),
      ReportTable(
        sheetName: 'أرباح المنتجات',
        headers: const [
          'المنتج',
          'الكمية',
          'الإيرادات',
          'التكلفة',
          'الربح',
          'الهامش%',
        ],
        rows: products
            .map(
              (r) => [
                r.name,
                r.isWeight
                    ? '${(r.qtyGrams / 1000).toStringAsFixed(3)} كجم'
                    : '${r.qtyUnits} قطعة',
                MoneyUtils.format(r.revenue),
                MoneyUtils.format(r.cost),
                MoneyUtils.format(r.profit),
                r.revenue == 0
                    ? '0%'
                    : '${(r.profit / r.revenue * 100).toStringAsFixed(1)}%',
              ],
            )
            .toList(),
      ),
    ];
  }

  Future<void> _exportProfitExcel() =>
      _doExport('تقرير_الأرباح_${_periodFileName()}', _buildProfitTables());

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 2 – المنتجات
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildProductsTables() {
    final rows = ref
        .read(productSalesProvider)
        .maybeWhen(data: (r) => r, orElse: () => const <ProductSalesRow>[]);
    final top = rows.take(20).toList();
    final slow = ([
      ...rows,
    ]..sort((a, b) => a.numericQty.compareTo(b.numericQty))).take(20).toList();

    List<List<String>> toTableRows(List<ProductSalesRow> list) => list
        .map(
          (r) => [
            r.name,
            r.isWeight
                ? '${(r.qtyGrams / 1000).toStringAsFixed(3)} كجم'
                : '${r.qtyUnits} قطعة',
            MoneyUtils.format(r.revenue),
          ],
        )
        .toList();

    return [
      ReportTable(
        sheetName: 'الأكثر مبيعاً',
        headers: const ['المنتج', 'الكمية', 'الإيرادات'],
        rows: toTableRows(top),
      ),
      ReportTable(
        sheetName: 'الأبطأ حركة',
        headers: const ['المنتج', 'الكمية', 'الإيرادات'],
        rows: toTableRows(slow),
      ),
    ];
  }

  Future<void> _exportProductsExcel() =>
      _doExport('تقرير_المنتجات_${_periodFileName()}', _buildProductsTables());

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 3 – المخزون
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildInventoryTables() {
    final summary = ref
        .read(inventorySummaryProvider)
        .maybeWhen(data: (s) => s, orElse: () => const InventorySummary());
    final movements = ref
        .read(movementSummaryProvider)
        .maybeWhen(data: (m) => m, orElse: () => const <MovementSummaryRow>[]);
    final locations = ref
        .read(locationValuationsProvider)
        .maybeWhen(
          data: (l) => l,
          orElse: () => const <LocationValuationRow>[],
        );

    const movLabels = <String, String>{
      'receiving': 'استلام بضاعة',
      'transferIn': 'تحويل وارد',
      'transferOut': 'تحويل صادر',
      'sale': 'مبيعات',
      'returnSale': 'مرتجعات',
      'waste': 'هالك',
      'damage': 'تالف',
      'stocktakeAdjust': 'تسوية جرد',
    };

    return [
      ReportTable(
        sheetName: 'ملخص المخزون',
        headers: const ['المؤشر', 'القيمة'],
        rows: [
          ['إجمالي الأصناف', '${summary.productCount}'],
          ['قيمة المخزون', MoneyUtils.format(summary.stockValue)],
          ['منتجات منخفضة', '${summary.lowStockCount}'],
          ['منتجات نفدت', '${summary.outOfStockCount}'],
        ],
      ),
      ReportTable(
        sheetName: 'حركات المخزون',
        headers: const ['النوع', 'عدد العمليات', 'الكمية', 'القيمة'],
        rows: movements
            .map(
              (m) => [
                movLabels[m.type] ?? m.type,
                '${m.count}',
                '${m.qty}',
                MoneyUtils.format(m.value),
              ],
            )
            .toList(),
      ),
      ReportTable(
        sheetName: 'تقييم المواقع',
        headers: const ['الموقع', 'عدد الأصناف', 'الكميات', 'القيمة'],
        rows: locations
            .map(
              (l) => [
                l.location == AppConstants.supermarketLocation
                    ? 'السوبر ماركت'
                    : 'المخزن',
                '${l.productCount}',
                '${l.totalUnits}',
                MoneyUtils.format(l.value),
              ],
            )
            .toList(),
      ),
    ];
  }

  Future<void> _exportInventoryExcel() =>
      _doExport('تقرير_المخزون_${_periodFileName()}', _buildInventoryTables());

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 5 – المرتجعات
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildReturnsTables() {
    final summary = ref
        .read(returnsSummaryProvider)
        .maybeWhen(data: (s) => s, orElse: () => const ReturnsSummary());
    final byReason = ref
        .read(returnsByReasonProvider)
        .maybeWhen(data: (r) => r, orElse: () => const <ReasonCountRow>[]);
    return [
      ReportTable(
        sheetName: 'ملخص المرتجعات',
        headers: const ['المؤشر', 'القيمة'],
        rows: [
          ['عدد المرتجعات', '${summary.count}'],
          ['إجمالي قيمة المرتجعات', MoneyUtils.format(summary.totalValue)],
          ['معدل الاسترجاع', '${summary.ratePct.toStringAsFixed(1)}%'],
        ],
      ),
      ReportTable(
        sheetName: 'حسب السبب',
        headers: const ['السبب', 'العدد', 'القيمة'],
        rows: byReason
            .map((r) => [r.reason, '${r.count}', MoneyUtils.format(r.value)])
            .toList(),
      ),
    ];
  }

  Future<void> _exportReturnsExcel() =>
      _doExport('تقرير_المرتجعات_${_periodFileName()}', _buildReturnsTables());

  // ─────────────────────────────────────────────────────────────────────────
  // Tab 6 – الهالك والتالف
  // ─────────────────────────────────────────────────────────────────────────

  List<ReportTable> _buildWasteTables() {
    final summary = ref
        .read(wasteDamageSummaryProvider)
        .maybeWhen(data: (s) => s, orElse: () => const WasteDamageSummary());
    final byReason = ref
        .read(damageByReasonProvider)
        .maybeWhen(data: (r) => r, orElse: () => const <ReasonCountRow>[]);
    final detail = ref
        .read(wasteDamageDetailProvider)
        .maybeWhen(
          data: (d) => d,
          orElse: () => const <WasteDamageDetailRow>[],
        );
    return [
      ReportTable(
        sheetName: 'ملخص الهالك',
        headers: const ['المؤشر', 'القيمة'],
        rows: [
          ['قيمة الهالك الطبيعي', MoneyUtils.format(summary.wasteValue)],
          ['قيمة التالف', MoneyUtils.format(summary.damageValue)],
          ['إجمالي الخسائر', MoneyUtils.format(summary.totalLoss)],
        ],
      ),
      ReportTable(
        sheetName: 'حسب السبب',
        headers: const ['السبب', 'العدد', 'القيمة'],
        rows: byReason
            .map((r) => [r.reason, '${r.count}', MoneyUtils.format(r.value)])
            .toList(),
      ),
      ReportTable(
        sheetName: 'التفاصيل',
        headers: const [
          'التاريخ',
          'المنتج',
          'النوع',
          'الموقع',
          'السبب',
          'القيمة',
        ],
        rows: detail
            .map(
              (r) => [
                DateFormat('yyyy/MM/dd').format(r.date),
                r.productName,
                r.kind == 'waste' ? 'هالك' : 'تالف',
                r.location == AppConstants.supermarketLocation
                    ? 'ماركت'
                    : 'مخزن',
                r.reason,
                MoneyUtils.format(r.value),
              ],
            )
            .toList(),
      ),
    ];
  }

  Future<void> _exportWasteExcel() =>
      _doExport('تقرير_الهالك_${_periodFileName()}', _buildWasteTables());
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _TabItem({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? VelocityColors.secondary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onPrimary,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
      ),
    );
  }
}
