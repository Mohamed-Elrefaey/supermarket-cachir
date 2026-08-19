import 'dart:io';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

// Width in logical pixels that maps to 576 printer dots (203 DPI, 72 mm printable).
const double kReceiptWidthPx = 576.0;

class ReceiptWidget extends ConsumerWidget {
  final ReceiptData data;

  const ReceiptWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dt = data.createdAt;
    final dateStr =
        '${dt.year}/${_p2(dt.month)}/${_p2(dt.day)}  ${_p2(dt.hour)}:${_p2(dt.minute)}';
    final settings = ref.watch(settingsProvider);
    final logoPath = settings.storeLogo;
    final hasLogo = logoPath.isNotEmpty && File(logoPath).existsSync();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: kReceiptWidthPx,
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 26,
            color: Colors.black,
            height: 1.6,
            decoration: TextDecoration.none,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Store logo ──────────────────────────────────────────────
              if (hasLogo) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 120,
                    maxWidth: 220,
                  ),
                  child: Image.file(File(logoPath), fit: BoxFit.contain),
                ),
                const SizedBox(height: 8),
              ],
              // ── Store name ──────────────────────────────────────────────
              Text(
                data.storeName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              if (data.storeAddress?.isNotEmpty == true) ...[
                const SizedBox(height: 6),
                Text(
                  data.storeAddress!,
                  textAlign: TextAlign.center,
                  style: _small,
                ),
              ],
              if (data.storePhone?.isNotEmpty == true) ...[
                const SizedBox(height: 2),
                Text(
                  data.storePhone!,
                  textAlign: TextAlign.center,
                  style: _small,
                ),
              ],
              const SizedBox(height: 12),
              _Divider(),

              // ── Return indicator ──────────────────────────────────────────
              if (data.isReturn) ...[
                const SizedBox(height: 8),
                Text(
                  'إيصال مرتجع',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ],
              const SizedBox(height: 8),

              // ── Invoice number (above the barcode) ────────────────────────
              Text(
                '${data.invoiceNumber > 0 ? data.invoiceNumber : data.invoiceId}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 6),
              // ── Barcode ───────────────────────────────────────────────────
              BarcodeWidget(
                barcode: Barcode.code128(),
                data: data.barcode ?? data.invoiceId.toString(),
                width: 350,
                height: 70,
                color: Colors.black,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                drawText: false,
              ),
              const SizedBox(height: 6),
              Text(
                data.barcode ?? '${data.invoiceId}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 6),
              Text(dateStr, textAlign: TextAlign.center, style: _small),
              if (data.cashierName?.isNotEmpty == true) ...[
                const SizedBox(height: 2),
                Text(
                  data.cashierName!,
                  textAlign: TextAlign.center,
                  style: _small,
                ),
              ],
              const SizedBox(height: 8),
              _Divider(),

              // ── Items ────────────────────────────────────────────────────
              const SizedBox(height: 8),
              _ItemHeader(),
              const SizedBox(height: 6),
              _ThinDivider(),
              const SizedBox(height: 4),
              ...data.lines.map((line) => _ItemRow(line: line)),

              // ── Totals ───────────────────────────────────────────────────
              const SizedBox(height: 4),
              _Divider(),
              const SizedBox(height: 8),
              if (!data.isReturn && data.discount > 0) ...[
                _TotalLine(
                  label: 'الخصم:',
                  value: '-${MoneyUtils.formatInvoice(data.discount)} ج.م',
                ),
                const SizedBox(height: 8),
              ],
              _TotalLine(
                label: data.isReturn ? 'الإجمالي بعد الإرجاع:' : 'الإجمالي:',
                value: '${MoneyUtils.formatInvoice(data.total)} ج.م',
                bold: true,
                fontSize: 34,
              ),
              const SizedBox(height: 10),

              // ── Returned items ─────────────────────────────────────────────
              if (data.isReturn && data.returnedLines.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Divider(),
                const SizedBox(height: 8),
                const Text(
                  'المنتجات المرتجعة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 6),
                _ItemHeader(),
                const SizedBox(height: 6),
                _ThinDivider(),
                const SizedBox(height: 4),
                ...data.returnedLines.map((line) => _ItemRow(line: line)),
                const SizedBox(height: 4),
                _Divider(),
              ],

              // ── Return reason ──────────────────────────────────────────────
              if (data.isReturn && data.returnReason != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('سبب الإرجاع:', style: _body),
                    Flexible(
                      child: Text(
                        data.returnReason!,
                        style: _body,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ],
              if (data.isReturn && data.returnedLines.isNotEmpty) ...[
                const SizedBox(height: 6),
                _Divider(),
                const SizedBox(height: 8),
                const Text(
                  'قيمة المسترد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 4),
                ...data.returnedLines.map((line) {
                  final qtyStr = line.qtyUnits > 0
                      ? '${line.qtyUnits}'
                      : '${(line.qtyGrams / 1000).toStringAsFixed(3)} كجم';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '${line.name} x $qtyStr',
                            style: _body,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${MoneyUtils.formatInvoice(line.lineTotal)} ج.م',
                          style: const TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
                _Divider(),
                const SizedBox(height: 8),
                _TotalLine(
                  label: 'إجمالي المسترد:',
                  value:
                      '${MoneyUtils.formatInvoice(data.returnedLines.fold<int>(0, (s, l) => s + l.lineTotal))} ج.م',
                  bold: true,
                  fontSize: 34,
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),

              // ── Commercial registration (bottom-left, small font) ─────────
              if (settings.commercialRegistration.isNotEmpty) ...[
                _Divider(),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'س.ت: ${settings.commercialRegistration}',
                      textAlign: TextAlign.left,
                      style: _tiny,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _p2(int n) => n.toString().padLeft(2, '0');

  static const _small = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 22,
    color: Colors.black,
    decoration: TextDecoration.none,
  );

  static const _tiny = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 16,
    color: Colors.black,
    decoration: TextDecoration.none,
  );

  static const _body = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 26,
    color: Colors.black,
    decoration: TextDecoration.none,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal helpers
// ─────────────────────────────────────────────────────────────────────────────

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 3),
  );
}

class _ThinDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 2),
  );
}

class _ItemHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          flex: 9,
          child: Text(
            'المنتج',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(width: 6),
        SizedBox(
          width: 70,
          child: Text(
            'كمية',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(width: 6),
        SizedBox(
          width: 110,
          child: Text(
            'سعر',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(width: 6),
        SizedBox(
          width: 120,
          child: Text(
            'المجموع',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final ReceiptLine line;
  const _ItemRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final qtyStr = line.qtyUnits > 0
        ? '${line.qtyUnits}'
        : '${(line.qtyGrams / 1000).toStringAsFixed(3)} كجم';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 9,
            child: Text(
              line.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 24,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 70,
            child: Text(
              qtyStr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 24,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 110,
            child: Text(
              MoneyUtils.formatInvoice(line.unitPrice),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 24,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 120,
            child: Text(
              MoneyUtils.formatInvoice(line.lineTotal),
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final double fontSize;

  const _TotalLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.fontSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'NotoSansArabic',
      fontSize: fontSize,
      fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
      color: Colors.black,
      decoration: TextDecoration.none,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shift Report Widget
// ─────────────────────────────────────────────────────────────────────────────

class ShiftReportWidget extends StatelessWidget {
  final ShiftReportData data;
  const ShiftReportWidget({super.key, required this.data});

  static const _small = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 20,
    color: Colors.black,
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    final openStr =
        '${data.openedAt.year}/${_p2(data.openedAt.month)}/${_p2(data.openedAt.day)}  '
        '${_p2(data.openedAt.hour)}:${_p2(data.openedAt.minute)}';
    final closeStr =
        '${data.closedAt.year}/${_p2(data.closedAt.month)}/${_p2(data.closedAt.day)}  '
        '${_p2(data.closedAt.hour)}:${_p2(data.closedAt.minute)}';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: kReceiptWidthPx,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 22,
            color: Colors.black,
            height: 1.4,
            decoration: TextDecoration.none,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                data.storeName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              if (data.storeAddress?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    data.storeAddress!,
                    textAlign: TextAlign.center,
                    style: _small,
                  ),
                ),
              if (data.storePhone?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'هاتف: ${data.storePhone}',
                    textAlign: TextAlign.center,
                    style: _small,
                  ),
                ),
              const SizedBox(height: 10),
              _Divider(),
              const SizedBox(height: 8),
              const Text(
                'تقرير الوردية',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              _kv('الوردية رقم:', '${data.shiftNumber ?? data.shiftId}'),
              if (data.cashierName != null) _kv('الكاشير:', data.cashierName!),
              const SizedBox(height: 6),
              _Divider(),
              const SizedBox(height: 6),
              _kv('تاريخ الفتح:', openStr),
              _kv('تاريخ الإغلاق:', closeStr),
              const SizedBox(height: 6),
              _Divider(),
              const SizedBox(height: 6),
              _kv(
                'رأس المال الافتتاحي',
                '${MoneyUtils.formatInvoice(data.openingFloat)} ج.م',
              ),
              _kv(
                'إجمالي المبيعات',
                '${MoneyUtils.formatInvoice(data.invoices.fold(0, (s, i) => s + i.total))} ج.م',
              ),
              if (data.drawerDeductions > 0)
                _kv(
                  'مشتريات من الدرج',
                  '-${MoneyUtils.formatInvoice(data.drawerDeductions)} ج.م',
                ),
              if (data.returns.isNotEmpty)
                _kv(
                  'إجمالي المرتجعات',
                  '-${MoneyUtils.formatInvoice(data.returns.fold(0, (s, r) => s + r.totalValue))} ج.م',
                ),
              const SizedBox(height: 4),
              _Divider(),
              const SizedBox(height: 4),
              _kv(
                'المتوقع',
                '${MoneyUtils.formatInvoice(data.expectedCash)} ج.م',
                bold: true,
              ),
              const SizedBox(height: 8),
              _Divider(),
              const SizedBox(height: 8),

              // ── Invoices list ──────────────────────────────────────────
              if (data.invoices.isNotEmpty) ...[
                Text(
                  'الفواتير (${data.invoices.length}):',
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 4),
                ...data.invoices.map(
                  (inv) => _kv(
                    '#${inv.id}',
                    '${MoneyUtils.formatInvoice(inv.total)} ج.م',
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // ── Returns list ───────────────────────────────────────────
              if (data.returns.isNotEmpty) ...[
                Text(
                  'المرتجعات (${data.returns.length}):',
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 4),
                ...data.returns.map(
                  (r) => _kv(
                    '#R-${r.id}',
                    '${MoneyUtils.formatInvoice(r.totalValue)} ج.م',
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // ── Goods receipts list ────────────────────────────────────
              if (data.goodsReceipts.isNotEmpty) ...[
                Text(
                  'أذون الاستلام (${data.goodsReceipts.length}):',
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 4),
                ...data.goodsReceipts.map(
                  (gr) => _kv(
                    '#${gr.id}${gr.fromDrawer ? ' (درج)' : ''}',
                    '${MoneyUtils.formatInvoice(gr.totalCost)} ج.م',
                  ),
                ),
                const SizedBox(height: 6),
              ],

              const SizedBox(height: 8),
              _Divider(),
              const SizedBox(height: 10),
              const Text(
                'شكراً لزيارتكم!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _kv(String k, String v, {bool bold = false}) {
    final s = TextStyle(
      fontFamily: 'NotoSansArabic',
      fontSize: 20,
      fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
      color: Colors.black,
      decoration: TextDecoration.none,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: s),
          Text(v, style: s),
        ],
      ),
    );
  }

  static String _p2(int n) => n.toString().padLeft(2, '0');
}
