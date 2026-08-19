import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/printing/receipt_widget.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';

class ShiftZReportData {
  final String storeName;
  final int shiftId;
  final int shiftNumber;
  final String? cashierName;
  final DateTime openedAt;
  final DateTime? closedAt;
  final int openingFloat;
  final int totalSales;
  final int cashSales;
  final int cardSales;
  final int returnsTotal;
  final int drawerDeductions;
  final int? expectedCash;
  final int? declaredCash;
  final int? variance;
  final int invoiceCount;
  final int returnCount;
  final DateTime printedAt;

  const ShiftZReportData({
    required this.storeName,
    required this.shiftId,
    required this.shiftNumber,
    this.cashierName,
    required this.openedAt,
    this.closedAt,
    required this.openingFloat,
    required this.totalSales,
    required this.cashSales,
    required this.cardSales,
    required this.returnsTotal,
    required this.drawerDeductions,
    this.expectedCash,
    this.declaredCash,
    this.variance,
    required this.invoiceCount,
    required this.returnCount,
    required this.printedAt,
  });

  bool get isClosed => closedAt != null;
}

class ShiftZReportWidget extends StatelessWidget {
  final ShiftZReportData data;
  const ShiftZReportWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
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
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                data.isClosed ? 'تقرير الوردية' : 'تقرير وردية مفتوحة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 10),
              _div(),
              const SizedBox(height: 10),
              _kv('رقم الوردية:', '#${data.shiftNumber}'),
              if (data.cashierName != null) _kv('الكاشير:', data.cashierName!),
              _kv('الفتح:', _dt(data.openedAt)),
              if (data.closedAt != null) _kv('الإغلاق:', _dt(data.closedAt!)),
              _kv('تاريخ الطباعة:', _dt(data.printedAt)),
              const SizedBox(height: 10),
              _div(),

              const SizedBox(height: 8),
              const Text(
                'ملخص المبيعات',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              _money('عدد الفواتير:', '${data.invoiceCount}'),
              _money(
                'إجمالي المبيعات:',
                '${MoneyUtils.formatInvoice(data.totalSales)} ج.م',
              ),
              _money(
                'نقداً:',
                '${MoneyUtils.formatInvoice(data.cashSales)} ج.م',
              ),

              const SizedBox(height: 10),
              _div(),
              const SizedBox(height: 8),
              const Text(
                'المرتجعات والخصومات',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              _money('عدد المرتجعات:', '${data.returnCount}'),
              _money(
                'قيمة المرتجعات:',
                '${MoneyUtils.formatInvoice(data.returnsTotal)} ج.م',
              ),
              _money(
                'مشتريات من الدرج:',
                '${MoneyUtils.formatInvoice(data.drawerDeductions)} ج.م',
              ),

              const SizedBox(height: 10),
              _div(),
              const SizedBox(height: 8),
              const Text(
                'الخزينة',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              _money(
                'رأس المال:',
                '${MoneyUtils.formatInvoice(data.openingFloat)} ج.م',
              ),
              if (data.expectedCash != null)
                _money(
                  'المتوقع:',
                  '${MoneyUtils.formatInvoice(data.expectedCash!)} ج.م',
                ),
              if (data.declaredCash != null)
                _money(
                  'المعلن:',
                  '${MoneyUtils.formatInvoice(data.declaredCash!)} ج.م',
                ),
              if (data.variance != null) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الفارق:',
                      style: TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${data.variance! >= 0 ? '+' : ''}${MoneyUtils.formatInvoice(data.variance!)} ج.م',
                      style: const TextStyle(
                        fontFamily: 'NotoSansArabic',
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _div(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  static String _dt(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}'
      '  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static Widget _div() => Container(
    height: 2,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 2),
  );

  static Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          k,
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        Text(
          v,
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
      ],
    ),
  );

  static Widget _money(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 20,
            color: Colors.black,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
      ],
    ),
  );
}
