import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/printing/receipt_widget.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';

class GoodsReceiptPrintLine {
  final String name;
  final bool isWeight;
  final int qtyUnits;
  final int qtyGrams;
  final int unitCost;
  final int lineTotal;
  const GoodsReceiptPrintLine({
    required this.name,
    required this.isWeight,
    required this.qtyUnits,
    required this.qtyGrams,
    required this.unitCost,
    required this.lineTotal,
  });
}

class GoodsReceiptPrintData {
  final String storeName;
  final int receiptId;
  final String supplierName;
  final DateTime createdAt;
  final List<GoodsReceiptPrintLine> lines;
  final int totalCost;
  const GoodsReceiptPrintData({
    required this.storeName,
    required this.receiptId,
    required this.supplierName,
    required this.createdAt,
    required this.lines,
    required this.totalCost,
  });
}

class GoodsReceiptPrintWidget extends StatelessWidget {
  final GoodsReceiptPrintData data;
  const GoodsReceiptPrintWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final d = data.createdAt;
    final dateStr =
        '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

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
            height: 1.5,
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
              const Text(
                'إذن استلام بضاعة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 10),
              _Divider(),
              const SizedBox(height: 10),
              _kv(
                'رقم الإذن:',
                '#GR-${data.receiptId.toString().padLeft(4, '0')}',
              ),
              const SizedBox(height: 2),
              _kv('التاريخ:', dateStr),
              const SizedBox(height: 2),
              _kv('المورد:', data.supplierName),
              const SizedBox(height: 10),
              _Divider(),
              const SizedBox(height: 8),
              _ItemHeader(),
              const SizedBox(height: 6),
              _ThinDivider(),
              const SizedBox(height: 4),
              ...data.lines.map(_ItemRow.new),
              const SizedBox(height: 4),
              _Divider(),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'الإجمالي:',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    '${MoneyUtils.formatInvoice(data.totalCost)} ج.م',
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
              const SizedBox(height: 8),
              _Divider(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _kv(String k, String v) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        k,
        style: const TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 18,
          color: Colors.black,
          decoration: TextDecoration.none,
        ),
      ),
      Text(
        v,
        style: const TextStyle(
          fontFamily: 'NotoSansArabic',
          fontSize: 18,
          color: Colors.black,
          decoration: TextDecoration.none,
        ),
      ),
    ],
  );
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 2),
  );
}

class _ThinDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    color: Colors.black54,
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
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(
          width: 80,
          child: Text(
            'الكمية',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(
          width: 90,
          child: Text(
            'التكلفة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        SizedBox(
          width: 100,
          child: Text(
            'الإجمالي',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 20,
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
  final GoodsReceiptPrintLine line;
  const _ItemRow(this.line);

  @override
  Widget build(BuildContext context) {
    final qtyStr = line.isWeight
        ? '${(line.qtyGrams / 1000).toStringAsFixed(3)} كجم'
        : '${line.qtyUnits}';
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
                fontSize: 20,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              qtyStr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 20,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              MoneyUtils.formatInvoice(line.unitCost),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 20,
                color: Colors.black,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              MoneyUtils.formatInvoice(line.lineTotal),
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: 'NotoSansArabic',
                fontSize: 20,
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
