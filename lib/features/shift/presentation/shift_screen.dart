import 'package:intl/intl.dart' hide TextDirection;
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/printing/shift_z_report_widget.dart';
import 'package:pos_supermarket/core/widgets/velocity_stat_card.dart';
import 'package:pos_supermarket/core/widgets/velocity_data_table.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/data/services/shift_recovery_service.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

class ShiftScreen extends ConsumerWidget {
  const ShiftScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shiftsAsync = ref.watch(_shiftsProvider);

    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: shiftsAsync.when(
        data: (view) => _buildContent(context, ref, view),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, _ShiftsView view) {
    final list = view.rows;
    final openShift = view.open;
    final totalSales = view.totalSales;
    final currentEmployee =
        (openShift != null && openShift.cashierName.isNotEmpty)
        ? openShift.cashierName
        : '—';

    return ListView(
      padding: const EdgeInsets.all(0),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.add_card,
                      iconBgColor: VelocityColors.secondaryContainer,
                      valueColor: VelocityColors.secondary,
                      label: 'الوردية الحالية',
                      value: openShift != null
                          ? 'مفتوحة (#${openShift.shiftNumber ?? openShift.id})'
                          : 'لا توجد',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.payments,
                      iconBgColor: VelocityColors.tertiaryFixed,
                      label: 'إجمالي المبيعات',
                      value: MoneyUtils.format(totalSales),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VelocityStatCard(
                      icon: Icons.person,
                      iconBgColor: VelocityColors.surfaceContainerHighest,
                      label: 'الموظف الحالي',
                      value: currentEmployee,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: openShift != null
                        ? GestureDetector(
                            onTap: () {},
                            child: Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: VelocityColors.secondary,
                                borderRadius: BorderRadius.circular(
                                  VelocityDims.borderRadiusFull,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: VelocityColors.onSecondary
                                          .withAlpha(25),
                                      borderRadius: BorderRadius.circular(
                                        VelocityDims.borderRadiusXl,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.close_fullscreen,
                                      color: VelocityColors.onSecondary,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Text(
                                      'إغلاق الوردية',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: VelocityColors.onSecondary,
                                        fontFamily: 'NotoSansArabic',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (view.total == 0)
                Container(
                  padding: const EdgeInsets.all(48),
                  decoration: BoxDecoration(
                    color: VelocityColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(
                      VelocityDims.borderRadiusFull,
                    ),
                    border: Border.all(color: VelocityColors.outlineVariant),
                  ),
                  child: Center(
                    child: Text(
                      'لا توجد ورديات',
                      style: TextStyle(
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ),
                )
              else
                VelocityDataTable(
                  header: Row(
                    children: [
                      Text(
                        'تاريخ الورديات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.search,
                        color: VelocityColors.onSurfaceVariant,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.filter_list,
                        color: VelocityColors.onSurfaceVariant,
                        size: 20,
                      ),
                    ],
                  ),
                  columns: const [
                    DataColumn(label: Text('رقم الوردية')),
                    DataColumn(label: Text('الكاشير')),
                    DataColumn(label: Text('تاريخ الفتح')),
                    DataColumn(label: Text('الحالة')),
                    DataColumn(label: Text('رأس المال')),
                    DataColumn(label: Text('المتوقع')),
                    DataColumn(label: Text('المعلن')),
                    DataColumn(label: Text('الفارق')),
                    DataColumn(label: Text('')),
                  ],
                  rows: list.map((s) {
                    final d = s.openedAt;
                    final date =
                        '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
                    final isOpen = s.status == 'open';
                    final variance = s.variance;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '#${s.shiftNumber ?? s.id}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: VelocityColors.onSurface,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            s.cashierName.isNotEmpty ? s.cashierName : '---',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: VelocityColors.onSurface,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            date,
                            style: TextStyle(
                              fontFamily: 'IBM Plex Mono',
                              color: VelocityColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        DataCell(
                          s.wasAutoClosedAndCanResume
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: VelocityColors.warningContainer,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    'مقفولة تلقائياً',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: VelocityColors.onWarningContainer,
                                      fontFamily: 'NotoSansArabic',
                                    ),
                                  ),
                                )
                              : _StatusBadge(isOpen: isOpen),
                        ),
                        DataCell(
                          Text(
                            MoneyUtils.format(s.openingFloat),
                            style: const TextStyle(fontFamily: 'IBM Plex Mono'),
                          ),
                        ),
                        DataCell(
                          Text(
                            isOpen
                                ? '---'
                                : (s.expectedCash != null
                                      ? MoneyUtils.format(s.expectedCash!)
                                      : '---'),
                            style: const TextStyle(fontFamily: 'IBM Plex Mono'),
                          ),
                        ),
                        DataCell(
                          Text(
                            isOpen
                                ? '---'
                                : (s.declaredCash != null
                                      ? MoneyUtils.format(s.declaredCash!)
                                      : '---'),
                            style: const TextStyle(fontFamily: 'IBM Plex Mono'),
                          ),
                        ),
                        DataCell(
                          variance == null || isOpen
                              ? const Text('---')
                              : Text(
                                  MoneyUtils.format(variance),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'IBM Plex Mono',
                                    color: variance >= 0
                                        ? VelocityColors.secondary
                                        : VelocityColors.error,
                                  ),
                                ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (s.wasAutoClosedAndCanResume)
                                IconButton(
                                  icon: Icon(
                                    Icons.play_circle_outline,
                                    size: 18,
                                    color: VelocityColors.secondary,
                                  ),
                                  tooltip: 'استكمال',
                                  onPressed: () =>
                                      _resumeShiftFromAdmin(context, ref, s),
                                ),
                              IconButton(
                                icon: Icon(
                                  Icons.remove_red_eye,
                                  size: 18,
                                  color: VelocityColors.onSurfaceVariant,
                                ),
                                onPressed: () =>
                                    _showShiftDetailDialog(context, ref, s),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: VelocityColors.error,
                                ),
                                onPressed: () => _deleteShift(context, ref, s),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                  footer: Builder(
                    builder: (_) {
                      final start = view.page * view.pageSize;
                      final pageCount = view.total == 0
                          ? 1
                          : ((view.total - 1) ~/ view.pageSize) + 1;
                      final hasPrev = view.page > 0;
                      final hasNext = view.page < pageCount - 1;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'عرض ${start + 1}–${start + list.length} من ${view.total} وردية  •  صفحة ${view.page + 1}/$pageCount',
                            style: TextStyle(
                              color: VelocityColors.onSurfaceVariant,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: hasPrev
                                    ? () =>
                                          ref
                                                  .read(
                                                    _shiftsPageProvider
                                                        .notifier,
                                                  )
                                                  .state =
                                              view.page - 1
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: VelocityColors.outlineVariant,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'السابق',
                                    style: TextStyle(
                                      color: hasPrev
                                          ? VelocityColors.onSurfaceVariant
                                          : VelocityColors.outlineVariant,
                                      fontFamily: 'NotoSansArabic',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: hasNext
                                    ? () =>
                                          ref
                                                  .read(
                                                    _shiftsPageProvider
                                                        .notifier,
                                                  )
                                                  .state =
                                              view.page + 1
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: hasNext
                                        ? VelocityColors.secondaryContainer
                                        : VelocityColors
                                              .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'التالي',
                                    style: TextStyle(
                                      color: hasNext
                                          ? VelocityColors.onSecondaryContainer
                                          : VelocityColors.onSurfaceVariant,
                                      fontFamily: 'NotoSansArabic',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showShiftDetailDialog(
    BuildContext context,
    WidgetRef ref,
    Shift shift,
  ) async {
    final db = ref.read(databaseProvider);

    final invoices =
        await (db.select(db.invoices)
              ..where((t) => t.shiftId.equals(shift.id))
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
              ]))
            .get();

    final returns =
        await (db.select(db.returns)
              ..where((t) => t.shiftId.equals(shift.id))
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
              ]))
            .get();

    final receipts =
        await (db.select(db.goodsReceipts)
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..where((t) => t.createdAt.isBiggerThanValue(shift.openedAt)))
            .get();

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.all(32),
          backgroundColor: VelocityColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          child: SizedBox(
            width: 900,
            height: 600,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: VelocityColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'تفاصيل الوردية',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: shift.status == 'open'
                              ? VelocityColors.secondaryContainer
                              : VelocityColors.outlineVariant,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          shift.status == 'open' ? 'مفتوحة' : 'مغلقة',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: shift.status == 'open'
                                ? VelocityColors.onSecondaryContainer
                                : VelocityColors.onSurfaceVariant,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            _printShiftZReport(context, ref, shift),
                        icon: const Icon(Icons.print_outlined, size: 16),
                        label: const Text('طباعة الوردية'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VelocityColors.secondary,
                          foregroundColor: VelocityColors.onSecondary,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: VelocityColors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    children: [
                      _DetailInfoChip(
                        label: 'رقم الوردية',
                        value: '#${shift.shiftNumber ?? shift.id}',
                      ),
                      const SizedBox(width: 16),
                      if (shift.cashierName.isNotEmpty) ...[
                        _DetailInfoChip(
                          label: 'الكاشير',
                          value: shift.cashierName,
                        ),
                        const SizedBox(width: 16),
                      ],
                      _DetailInfoChip(
                        label: 'تاريخ الفتح',
                        value: DateFormat(
                          'yyyy/MM/dd HH:mm',
                          'ar',
                        ).format(shift.openedAt),
                      ),
                      const SizedBox(width: 16),
                      if (shift.closedAt != null)
                        _DetailInfoChip(
                          label: 'تاريخ الإغلاق',
                          value: DateFormat(
                            'yyyy/MM/dd HH:mm',
                            'ar',
                          ).format(shift.closedAt!),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: DefaultTabController(
                    length: 3,
                    child: Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          decoration: BoxDecoration(
                            color: VelocityColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(
                              VelocityDims.borderRadiusLg,
                            ),
                          ),
                          child: TabBar(
                            labelColor: VelocityColors.onSurface,
                            unselectedLabelColor:
                                VelocityColors.onSurfaceVariant,
                            indicatorColor: VelocityColors.secondary,
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontFamily: 'NotoSansArabic',
                              fontSize: 14,
                            ),
                            tabs: [
                              Tab(text: 'الفواتير (${invoices.length})'),
                              Tab(text: 'المرتجعات (${returns.length})'),
                              Tab(text: 'إذونات الاستلام (${receipts.length})'),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _InvoiceTab(
                                invoices: invoices,
                                onTap: (inv) =>
                                    _showInvoiceDetailDialog(context, ref, inv),
                              ),
                              _ReturnsTab(
                                returns: returns,
                                onTap: (ret) =>
                                    _showReturnDetailDialog(context, ref, ret),
                              ),
                              _ReceiptsTab(
                                receipts: receipts,
                                onTap: (rec) {
                                  Navigator.of(ctx).pop();
                                  context.push('/goods-receiving/${rec.id}');
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showInvoiceDetailDialog(
    BuildContext context,
    WidgetRef ref,
    Invoice invoice,
  ) async {
    final db = ref.read(databaseProvider);
    final lines = await (db.select(
      db.invoiceLines,
    )..where((t) => t.invoiceId.equals(invoice.id))).get();
    final cashierName = await _cashierNameForInvoice(db, invoice);

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.all(32),
          backgroundColor: VelocityColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          child: SizedBox(
            width: 650,
            height: 520,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: VelocityColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'تفاصيل الفاتورة',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: () => _printInvoice(context, ref, invoice),
                        icon: const Icon(Icons.print_outlined, size: 16),
                        label: const Text('طباعة الفاتورة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VelocityColors.secondary,
                          foregroundColor: VelocityColors.onSecondary,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: VelocityColors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    children: [
                      _DetailInfoChip(
                        label: 'رقم الفاتورة',
                        value: '#${invoice.id}',
                      ),
                      const SizedBox(width: 12),
                      _DetailInfoChip(label: 'الكاشير', value: cashierName),
                      const SizedBox(width: 12),
                      _DetailInfoChip(
                        label: 'التاريخ',
                        value: DateFormat(
                          'yyyy/MM/dd HH:mm',
                          'ar',
                        ).format(invoice.createdAt),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Text(
                        'المنتجات',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${lines.length} صنف',
                        style: TextStyle(
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: lines.length,
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      final qty = line.qtyUnits > 0
                          ? '${line.qtyUnits} وحدة'
                          : '${(line.qtyGrams / 1000).toStringAsFixed(3)} كجم';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: VelocityColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(
                            VelocityDims.borderRadiusLg,
                          ),
                          border: Border.all(
                            color: VelocityColors.outlineVariant,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                line.productName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: VelocityColors.onSurface,
                                  fontFamily: 'NotoSansArabic',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              qty,
                              style: TextStyle(
                                fontSize: 13,
                                color: VelocityColors.onSurfaceVariant,
                                fontFamily: 'NotoSansArabic',
                              ),
                            ),
                            const SizedBox(width: 20),
                            SizedBox(
                              width: 80,
                              child: Text(
                                MoneyUtils.format(line.unitPrice),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontFamily: 'IBM Plex Mono',
                                  fontSize: 13,
                                  color: VelocityColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            SizedBox(
                              width: 90,
                              child: Text(
                                MoneyUtils.format(line.lineTotal),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'IBM Plex Mono',
                                  color: VelocityColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: VelocityColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'المجموع الفرعي: ${MoneyUtils.format(invoice.subtotal)}',
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              color: VelocityColors.onSurfaceVariant,
                            ),
                          ),
                          if (invoice.discount > 0)
                            Text(
                              'الخصم: -${MoneyUtils.format(invoice.discount)}',
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                color: VelocityColors.error,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            'الإجمالي: ${MoneyUtils.format(invoice.total)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFamily: 'NotoSansArabic',
                              fontSize: 18,
                              color: VelocityColors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showReturnDetailDialog(
    BuildContext context,
    WidgetRef ref,
    Return ret,
  ) async {
    final db = ref.read(databaseProvider);
    final items = await (db.select(
      db.returnItems,
    )..where((t) => t.returnId.equals(ret.id))).get();

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.all(32),
          backgroundColor: VelocityColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          child: SizedBox(
            width: 600,
            height: 450,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: VelocityColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'تفاصيل المرتجع',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: VelocityColors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.close,
                            size: 20,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Row(
                    children: [
                      _DetailInfoChip(
                        label: 'رقم المرتجع',
                        value: '#${ret.id}',
                      ),
                      const SizedBox(width: 12),
                      _DetailInfoChip(
                        label: 'الفاتورة',
                        value: '#${ret.invoiceId}',
                      ),
                      const SizedBox(width: 12),
                      _DetailInfoChip(
                        label: 'التاريخ',
                        value: DateFormat(
                          'yyyy/MM/dd HH:mm',
                          'ar',
                        ).format(ret.createdAt),
                      ),
                    ],
                  ),
                ),
                if (ret.reason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                    child: Row(
                      children: [
                        Text(
                          'السبب: ',
                          style: TextStyle(
                            color: VelocityColors.onSurfaceVariant,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          ret.reason,
                          style: TextStyle(
                            color: VelocityColors.onSurface,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Text(
                        'المنتجات المرتجعة',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${items.length} صنف',
                        style: TextStyle(
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final qty = (item.qtyUnits ?? 0) > 0
                          ? '${item.qtyUnits} وحدة'
                          : '${((item.qtyGrams ?? 0) / 1000).toStringAsFixed(3)} كجم';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: VelocityColors.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(
                            VelocityDims.borderRadiusLg,
                          ),
                          border: Border.all(
                            color: VelocityColors.error.withAlpha(60),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 32,
                              decoration: BoxDecoration(
                                color: VelocityColors.error,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'منتج #${item.productId}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: VelocityColors.onSurface,
                                  fontFamily: 'NotoSansArabic',
                                ),
                              ),
                            ),
                            Text(
                              qty,
                              style: TextStyle(
                                fontSize: 13,
                                color: VelocityColors.onSurfaceVariant,
                                fontFamily: 'NotoSansArabic',
                              ),
                            ),
                            const SizedBox(width: 20),
                            SizedBox(
                              width: 90,
                              child: Text(
                                MoneyUtils.format(item.lineValuePiastres),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'IBM Plex Mono',
                                  color: VelocityColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: VelocityColors.outlineVariant),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Spacer(),
                      Text(
                        'الإجمالي: ${MoneyUtils.format(ret.totalValuePiastres)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFamily: 'NotoSansArabic',
                          fontSize: 18,
                          color: VelocityColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Resume an auto-closed shift from the admin panel. Already inside the admin
  /// area (PIN verified), so just re-confirm, reopen, and send the cashier to
  /// the POS screen with the shift active.
  Future<void> _resumeShiftFromAdmin(
    BuildContext context,
    WidgetRef ref,
    Shift shift,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'استكمال الوردية',
            style: TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          content: Text(
            'سيتم إعادة فتح الوردية #${shift.shiftNumber ?? shift.id} '
            'والعودة لشاشة الكاشير.\n\n'
            'ملاحظة: لن تتمكن من فتح وردية جديدة إلا بعد إغلاق هذه الوردية.',
            style: const TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'تأكيد الاستكمال',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirm != true || !context.mounted) return;

    await ref.read(shiftRecoveryServiceProvider).resumeShift(shift.id);
    // Hand control back to the cashier on the POS screen.
    await ref.read(authProvider.notifier).demoteToCashier();
    final userId = ref.read(authProvider).user?.id ?? shift.cashierId;
    await ref.read(posProvider.notifier).loadActiveShift(userId);
    ref.invalidate(_shiftsProvider);
    if (!context.mounted) return;
    context.go('/pos');
  }

  Future<void> _deleteShift(
    BuildContext context,
    WidgetRef ref,
    Shift shift,
  ) async {
    final db = ref.read(databaseProvider);

    final invoiceCount =
        await (db.select(db.invoices)..where((t) => t.shiftId.equals(shift.id)))
            .get()
            .then((r) => r.length)
            .catchError((_) => 0);

    final confirmMsg = invoiceCount > 0
        ? 'الوردية #${shift.shiftNumber ?? shift.id} تحتوي على $invoiceCount فاتورة. سيتم حذف الفواتير والمرتجعات وجميع البيانات المرتبطة. هل أنت متأكد؟'
        : 'هل أنت متأكد من حذف الوردية #${shift.shiftNumber ?? shift.id}؟';

    if (!context.mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: VelocityColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          title: const Text(
            'تأكيد الحذف',
            style: TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          content: Text(
            confirmMsg,
            style: const TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: VelocityColors.error,
                foregroundColor: VelocityColors.onError,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'حذف',
                style: TextStyle(fontFamily: 'NotoSansArabic'),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirm != true || !context.mounted) return;

    final invoiceIds =
        await (db.select(db.invoices)..where((t) => t.shiftId.equals(shift.id)))
            .get()
            .then((r) => r.map((i) => i.id).toList());

    final returnIds =
        await (db.select(db.returns)..where((t) => t.shiftId.equals(shift.id)))
            .get()
            .then((r) => r.map((ret) => ret.id).toList());

    for (final rid in returnIds) {
      await (db.delete(
        db.returnItems,
      )..where((t) => t.returnId.equals(rid))).go();
    }
    await (db.delete(
      db.returns,
    )..where((t) => t.shiftId.equals(shift.id))).go();

    for (final iid in invoiceIds) {
      await (db.delete(
        db.payments,
      )..where((t) => t.invoiceId.equals(iid))).go();
      await (db.delete(
        db.invoiceLines,
      )..where((t) => t.invoiceId.equals(iid))).go();
    }
    await (db.delete(
      db.invoices,
    )..where((t) => t.shiftId.equals(shift.id))).go();

    await (db.delete(db.shifts)..where((t) => t.id.equals(shift.id))).go();

    if (context.mounted) {
      ref.invalidate(_shiftsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            invoiceCount > 0
                ? 'تم حذف الوردية و $invoiceCount فاتورة مرتبطة'
                : 'تم حذف الوردية',
            style: const TextStyle(fontFamily: 'NotoSansArabic'),
          ),
          backgroundColor: VelocityColors.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // ─── Print helpers ────────────────────────────────────────────────────────

  /// Builds the Z-report data from the shift + its invoices, returns, payments,
  /// and drawer-receipts, then prints via the existing image pipeline.
  Future<void> _printShiftZReport(
    BuildContext context,
    WidgetRef ref,
    Shift shift,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final db = ref.read(databaseProvider);
    // Sales
    final invoices = await (db.select(
      db.invoices,
    )..where((i) => i.shiftId.equals(shift.id))).get();
    final invoiceIds = invoices.map((i) => i.id).toList();
    final totalSales = invoices.fold<int>(0, (s, i) => s + i.total);

    // Cash vs card breakdown via payments
    final payments = invoiceIds.isEmpty
        ? <Payment>[]
        : await (db.select(
            db.payments,
          )..where((p) => p.invoiceId.isIn(invoiceIds))).get();
    final cashSales = payments
        .where((p) => p.method == 'cash')
        .fold<int>(0, (s, p) => s + p.amount);
    final cardSales = payments
        .where((p) => p.method == 'card')
        .fold<int>(0, (s, p) => s + p.amount);

    // Returns for the shift
    final returns = await (db.select(
      db.returns,
    )..where((r) => r.shiftId.equals(shift.id))).get();
    final returnsTotal = returns.fold<int>(
      0,
      (s, r) => s + r.totalValuePiastres,
    );

    // Drawer receipts after shift open
    final endTime = shift.closedAt ?? DateTime.now();
    final drawerRows =
        await (db.select(db.goodsReceipts)..where(
              (g) =>
                  g.fromDrawer.equals(true) &
                  g.createdAt.isBetweenValues(shift.openedAt, endTime),
            ))
            .get();
    final drawerDeductions = drawerRows.fold<int>(0, (s, r) => s + r.totalCost);

    // Cashier name — prefer the name entered when the shift was opened.
    String? cashierName = shift.cashierName.isNotEmpty
        ? shift.cashierName
        : null;
    if (cashierName == null) {
      final users = await (db.select(
        db.users,
      )..where((u) => u.id.equals(shift.cashierId))).get();
      if (users.isNotEmpty) cashierName = users.first.name;
    }

    final data = ShiftZReportData(
      storeName: settings.storeName,
      shiftId: shift.id,
      shiftNumber: shift.shiftNumber ?? shift.id,
      cashierName: cashierName,
      openedAt: shift.openedAt,
      closedAt: shift.closedAt,
      openingFloat: shift.openingFloat,
      totalSales: totalSales,
      cashSales: cashSales,
      cardSales: cardSales,
      returnsTotal: returnsTotal,
      drawerDeductions: drawerDeductions,
      expectedCash: shift.expectedCash,
      declaredCash: shift.declaredCash,
      variance: shift.variance,
      invoiceCount: invoices.length,
      returnCount: returns.length,
      printedAt: DateTime.now(),
    );

    if (!context.mounted) return;
    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printShiftZReportAsImage(
      context,
      printerName,
      data,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '✓ تم إرسال تقرير الوردية للطباعة'),
        backgroundColor: err != null ? Colors.orange : Colors.green,
      ),
    );
  }

  /// Rebuilds a `ReceiptData` from the stored invoice + its lines and prints
  /// via the existing image-based receipt pipeline.
  Future<void> _printInvoice(
    BuildContext context,
    WidgetRef ref,
    Invoice invoice,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final db = ref.read(databaseProvider);
    final lines = await (db.select(
      db.invoiceLines,
    )..where((l) => l.invoiceId.equals(invoice.id))).get();
    final payment =
        await (db.select(db.payments)
              ..where((p) => p.invoiceId.equals(invoice.id))
              ..limit(1))
            .getSingleOrNull();

    final cashierName = await _cashierNameForInvoice(db, invoice);

    final receipt = ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress.isNotEmpty
          ? settings.storeAddress
          : null,
      storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
      invoiceId: invoice.id,
      invoiceNumber: invoice.number,
      barcode: invoice.barcode,
      lines: lines
          .map(
            (l) => ReceiptLine(
              name: l.productName,
              qtyUnits: l.qtyUnits,
              qtyGrams: l.qtyGrams,
              unitPrice: l.unitPrice,
              lineTotal: l.lineTotal,
            ),
          )
          .toList(),
      subtotal: invoice.subtotal,
      discount: invoice.discount,
      total: invoice.total,
      amountReceived: payment?.amount ?? invoice.total,
      change: payment?.changeGiven ?? 0,
      paymentMethod: payment?.method ?? 'cash',
      createdAt: invoice.createdAt,
      cashierName: cashierName,
    );

    if (!context.mounted) return;
    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printReceiptAsImage(
      context,
      printerName,
      receipt,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '✓ تم إرسال الفاتورة للطباعة'),
        backgroundColor: err != null ? Colors.orange : Colors.green,
      ),
    );
  }
}

/// Display cashier name for an invoice: prefer the name stored on the
/// invoice's shift; fall back to the user record for legacy shifts.
Future<String> _cashierNameForInvoice(AppDatabase db, Invoice invoice) async {
  final shift = await (db.select(
    db.shifts,
  )..where((s) => s.id.equals(invoice.shiftId))).getSingleOrNull();
  if (shift != null && shift.cashierName.isNotEmpty) return shift.cashierName;
  final users = await (db.select(
    db.users,
  )..where((u) => u.id.equals(invoice.cashierId))).get();
  return users.isNotEmpty ? users.first.name : '---';
}

class _StatusBadge extends StatelessWidget {
  final bool isOpen;
  const _StatusBadge({required this.isOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen
            ? VelocityColors.secondaryContainer
            : VelocityColors.outlineVariant,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        isOpen ? 'مفتوحة' : 'مغلقة',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isOpen
              ? VelocityColors.onSecondaryContainer
              : VelocityColors.onSurfaceVariant,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }
}

class _DetailInfoChip extends StatelessWidget {
  final String label;
  final String value;
  const _DetailInfoChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusLg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onSurface,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceTab extends StatelessWidget {
  final List<Invoice> invoices;
  final void Function(Invoice invoice) onTap;
  const _InvoiceTab({required this.invoices, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (invoices.isEmpty) {
      return Center(
        child: Text(
          'لا توجد فواتير في هذه الوردية',
          style: TextStyle(
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: invoices.length,
      itemBuilder: (context, index) {
        final inv = invoices[index];
        final time = DateFormat('HH:mm', 'ar').format(inv.createdAt);
        return GestureDetector(
          onTap: () => onTap(inv),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: VelocityColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(VelocityDims.borderRadiusLg),
              border: Border.all(color: VelocityColors.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: VelocityColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(
                      VelocityDims.borderRadiusXl,
                    ),
                  ),
                  child: Icon(
                    Icons.receipt,
                    size: 20,
                    color: VelocityColors.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'فاتورة #${inv.id}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left,
                  size: 20,
                  color: VelocityColors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  MoneyUtils.format(inv.total),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFamily: 'IBM Plex Mono',
                    fontSize: 15,
                    color: VelocityColors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReturnsTab extends StatelessWidget {
  final List<Return> returns;
  final void Function(Return ret) onTap;
  const _ReturnsTab({required this.returns, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (returns.isEmpty) {
      return Center(
        child: Text(
          'لا توجد مرتجعات في هذه الوردية',
          style: TextStyle(
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: returns.length,
      itemBuilder: (context, index) {
        final ret = returns[index];
        final time = DateFormat('HH:mm', 'ar').format(ret.createdAt);
        return GestureDetector(
          onTap: () => onTap(ret),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: VelocityColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(VelocityDims.borderRadiusLg),
              border: Border.all(color: VelocityColors.error.withAlpha(60)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: VelocityColors.errorContainer,
                    borderRadius: BorderRadius.circular(
                      VelocityDims.borderRadiusXl,
                    ),
                  ),
                  child: Icon(
                    Icons.assignment_return,
                    size: 20,
                    color: VelocityColors.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'مرتجع #${ret.id}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: VelocityColors.onSurface,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(فاتورة #${ret.invoiceId})',
                            style: TextStyle(
                              fontSize: 12,
                              color: VelocityColors.onSurfaceVariant,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                        ],
                      ),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left,
                  size: 20,
                  color: VelocityColors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      MoneyUtils.format(ret.totalValuePiastres),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFamily: 'IBM Plex Mono',
                        fontSize: 15,
                        color: VelocityColors.error,
                      ),
                    ),
                    Text(
                      ret.reason,
                      style: TextStyle(
                        fontSize: 11,
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReceiptsTab extends StatelessWidget {
  final List<GoodsReceipt> receipts;
  final void Function(GoodsReceipt receipt) onTap;
  const _ReceiptsTab({required this.receipts, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (receipts.isEmpty) {
      return Center(
        child: Text(
          'لا توجد إذونات استلام في هذه الوردية',
          style: TextStyle(
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: receipts.length,
      itemBuilder: (context, index) {
        final rec = receipts[index];
        final time = DateFormat('HH:mm', 'ar').format(rec.createdAt);
        return GestureDetector(
          onTap: () => onTap(rec),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: VelocityColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(VelocityDims.borderRadiusLg),
              border: Border.all(color: VelocityColors.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: VelocityColors.tertiaryFixed,
                    borderRadius: BorderRadius.circular(
                      VelocityDims.borderRadiusXl,
                    ),
                  ),
                  child: Icon(
                    Icons.inventory_2,
                    size: 20,
                    color: VelocityColors.onSurface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إذن استلام #${rec.id}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left,
                  size: 20,
                  color: VelocityColors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      MoneyUtils.format(rec.totalCost),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFamily: 'IBM Plex Mono',
                        fontSize: 15,
                        color: VelocityColors.onSurface,
                      ),
                    ),
                    if (rec.reference != null)
                      Text(
                        rec.reference!,
                        style: TextStyle(
                          fontSize: 11,
                          color: VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Current page of the shifts table (50 rows/page) — avoids rendering tens of
/// thousands of rows at once (which hard-freezes the UI).
final _shiftsPageProvider = StateProvider.autoDispose<int>((_) => 0);

typedef _ShiftsView = ({
  List<Shift> rows,
  int total,
  Shift? open,
  int totalSales,
  int page,
  int pageSize,
});

final _shiftsProvider = FutureProvider.autoDispose<_ShiftsView>((ref) async {
  final db = ref.watch(databaseProvider);
  const pageSize = 50;
  final reqPage = ref.watch(_shiftsPageProvider);

  final total =
      (await db.customSelect('SELECT COUNT(*) AS c FROM shifts').getSingle())
          .read<int>('c');
  final maxPage = total == 0 ? 0 : ((total - 1) ~/ pageSize);
  final page = reqPage.clamp(0, maxPage);

  final open =
      await (db.select(db.shifts)
            ..where((s) => s.status.equals('open'))
            ..limit(1))
          .getSingleOrNull();
  final totalSales =
      (await db
              .customSelect(
                'SELECT COALESCE(SUM(expected_cash),0) AS s FROM shifts',
              )
              .getSingle())
          .read<int>('s');

  // Only the current page is loaded — never all 50k rows.
  final rows =
      await (db.select(db.shifts)
            ..orderBy([
              (s) =>
                  OrderingTerm(expression: s.openedAt, mode: OrderingMode.desc),
            ])
            ..limit(pageSize, offset: page * pageSize))
          .get();

  return (
    rows: rows,
    total: total,
    open: open,
    totalSales: totalSales,
    page: page,
    pageSize: pageSize,
  );
});
