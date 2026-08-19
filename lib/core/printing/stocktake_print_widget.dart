import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/printing/receipt_widget.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';

class StocktakePrintLine {
  final String name;
  final String location; // 'supermarket' or 'stockroom'
  final bool isWeight;
  final int expectedUnits;
  final int expectedGrams;
  final int countedUnits;
  final int countedGrams;
  final int varianceValue; // signed piastres

  const StocktakePrintLine({
    required this.name,
    required this.location,
    required this.isWeight,
    required this.expectedUnits,
    required this.expectedGrams,
    required this.countedUnits,
    required this.countedGrams,
    required this.varianceValue,
  });

  int get varianceUnits => countedUnits - expectedUnits;
  int get varianceGrams => countedGrams - expectedGrams;
}

class StocktakePrintData {
  final String storeName;
  final int stocktakeId;
  final List<String> locations;
  final String scope; // 'full' or 'partial'
  final DateTime createdAt;
  final List<StocktakePrintLine> lines; // only lines WITH a variance
  final int totalProductCount;
  final int varianceCount;
  final int totalVarianceValue;

  const StocktakePrintData({
    required this.storeName,
    required this.stocktakeId,
    required this.locations,
    required this.scope,
    required this.createdAt,
    required this.lines,
    required this.totalProductCount,
    required this.varianceCount,
    required this.totalVarianceValue,
  });
}

class StocktakePrintWidget extends StatelessWidget {
  final StocktakePrintData data;
  const StocktakePrintWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final d = data.createdAt;
    final dateStr =
        '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
    final locLabel = data.locations.length > 1
        ? 'السوبر ماركت + المخزن'
        : (data.locations.first == 'supermarket' ? 'السوبر ماركت' : 'المخزن');
    final scopeLabel = data.scope == 'full' ? 'كامل' : 'جزئي';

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
              const Text(
                'تقرير جرد المخزون',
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
                'رقم الجرد:',
                '#ST-${data.stocktakeId.toString().padLeft(3, '0')}',
              ),
              _kv('التاريخ:', dateStr),
              _kv('الموقع:', locLabel),
              _kv('النطاق:', scopeLabel),
              const SizedBox(height: 8),
              _Divider(),
              const SizedBox(height: 8),
              _kv('عدد المنتجات:', '${data.totalProductCount}'),
              _kv('منتجات بفروقات:', '${data.varianceCount}'),
              _kv(
                'صافي قيمة الفرق:',
                '${MoneyUtils.formatInvoice(data.totalVarianceValue)} ج.م',
              ),
              const SizedBox(height: 10),
              _Divider(),
              const SizedBox(height: 8),
              if (data.lines.isEmpty)
                const Text(
                  'لا توجد فروقات',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'NotoSansArabic', fontSize: 22),
                )
              else ...[
                const Text(
                  'الفروقات:',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                ...data.lines.map(_Line.new),
              ],
              const SizedBox(height: 14),
              _Divider(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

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
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 2,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 2),
  );
}

class _Line extends StatelessWidget {
  final StocktakePrintLine line;
  const _Line(this.line);

  @override
  Widget build(BuildContext context) {
    final loc = line.location == 'supermarket' ? 'الماركت' : 'المخزن';
    final expStr = line.isWeight
        ? '${(line.expectedGrams / 1000).toStringAsFixed(3)} كجم'
        : '${line.expectedUnits}';
    final cntStr = line.isWeight
        ? '${(line.countedGrams / 1000).toStringAsFixed(3)} كجم'
        : '${line.countedUnits}';
    final varNum = line.isWeight ? line.varianceGrams : line.varianceUnits;
    final varStr = '${varNum >= 0 ? '+' : ''}$varNum';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            line.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              children: [
                Text(
                  '[$loc]  $expStr → $cntStr',
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 18,
                  ),
                ),
                const Spacer(),
                Text(
                  varStr,
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
