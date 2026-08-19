import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/printing/receipt_widget.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';

class ReturnReceiptData {
  final String storeName;
  final String? storeAddress;
  final String? storePhone;
  final int returnId;
  final int originalInvoiceId;
  final DateTime createdAt;
  final String? cashierName;
  final String reason;
  final List<ReturnReceiptLine> lines;
  final int totalValue;

  const ReturnReceiptData({
    required this.storeName,
    this.storeAddress,
    this.storePhone,
    required this.returnId,
    required this.originalInvoiceId,
    required this.createdAt,
    this.cashierName,
    required this.reason,
    required this.lines,
    required this.totalValue,
  });

  String get formattedReturnNumber =>
      '#R-${returnId.toString().padLeft(5, '0')}';
}

class ReturnReceiptLine {
  final String name;
  final int qtyUnits;
  final int qtyGrams;
  final int unitPrice;
  final int lineTotal;
  final bool isWeight;

  const ReturnReceiptLine({
    required this.name,
    this.qtyUnits = 0,
    this.qtyGrams = 0,
    required this.unitPrice,
    required this.lineTotal,
    this.isWeight = false,
  });
}

class ReturnReceiptWidget extends StatelessWidget {
  final ReturnReceiptData data;

  const ReturnReceiptWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final dt = data.createdAt;
    final dateStr =
        '${dt.year}/${_p2(dt.month)}/${_p2(dt.day)}  ${_p2(dt.hour)}:${_p2(dt.minute)}';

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
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'إيصال مرتجع',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              if (data.storeAddress?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(
                  data.storeAddress!,
                  textAlign: TextAlign.center,
                  style: _small,
                ),
              ],
              if (data.storePhone?.isNotEmpty == true) ...[
                const SizedBox(height: 2),
                Text(
                  'هاتف: ${data.storePhone}',
                  textAlign: TextAlign.center,
                  style: _small,
                ),
              ],
              const SizedBox(height: 12),
              _Divider(),

              const SizedBox(height: 10),
              _kv('رقم المرتجع:', data.formattedReturnNumber),
              const SizedBox(height: 2),
              _kv('تاريخ الإرجاع:', dateStr),
              const SizedBox(height: 2),
              _kv('فاتورة أصلية:', '#${data.originalInvoiceId}'),
              if (data.cashierName?.isNotEmpty == true) ...[
                const SizedBox(height: 2),
                _kv('الكاشير:', data.cashierName!),
              ],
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
                    'إجمالي قيمة المرتجع:',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    '${MoneyUtils.formatInvoice(data.totalValue)} ج.م',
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('سبب الإرجاع:', style: _body),
                  Flexible(
                    child: Text(
                      data.reason,
                      style: _body,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _Divider(),
              const SizedBox(height: 12),
              const Text(
                'تم استرداد المبلغ للعميل',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 24,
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

  static String _p2(int n) => n.toString().padLeft(2, '0');

  static Widget _kv(String k, String v) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(k, style: _small),
      Text(v, style: _small),
    ],
  );

  static const _small = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 18,
    color: Colors.black,
    decoration: TextDecoration.none,
  );

  static const _body = TextStyle(
    fontFamily: 'NotoSansArabic',
    fontSize: 22,
    color: Colors.black,
    decoration: TextDecoration.none,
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
          width: 60,
          child: Text(
            'كمية',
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
            'سعر',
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
          width: 110,
          child: Text(
            'المجموع',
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
  final ReturnReceiptLine line;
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
            width: 60,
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
            width: 100,
            child: Text(
              MoneyUtils.formatInvoice(line.unitPrice),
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
            width: 110,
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
