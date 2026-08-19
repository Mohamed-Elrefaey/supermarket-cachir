import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/printing/receipt_widget.dart';

// ── Data model ───────────────────────────────────────────────────────────────

class ReportReceiptSection {
  final String title;
  final List<(String, String)> rows;
  const ReportReceiptSection({required this.title, required this.rows});
}

class ReportReceiptData {
  final String storeName;
  final String reportTitle;
  final String period;
  final List<ReportReceiptSection> sections;
  final DateTime printedAt;
  const ReportReceiptData({
    required this.storeName,
    required this.reportTitle,
    required this.period,
    required this.sections,
    required this.printedAt,
  });
}

// ── Widget ───────────────────────────────────────────────────────────────────

class ReportReceiptWidget extends StatelessWidget {
  final ReportReceiptData data;
  const ReportReceiptWidget({super.key, required this.data});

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
            fontSize: 20,
            color: Colors.black,
            height: 1.5,
            decoration: TextDecoration.none,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Store name
              Text(
                data.storeName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              // Report title
              Text(
                data.reportTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              // Period
              Text(
                data.period,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 18,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'طُبع: ${_fmtDt(data.printedAt)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 16,
                  color: Colors.black,
                ),
              ),
              _div(),
              // Sections
              for (final section in data.sections) ...[
                const SizedBox(height: 6),
                Text(
                  section.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                for (final row in section.rows) _kv(row.$1, row.$2),
                _div(),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmtDt(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}'
      '  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static Widget _div() => Container(
    height: 2,
    color: Colors.black,
    margin: const EdgeInsets.symmetric(vertical: 8),
  );

  static Widget _kv(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'NotoSansArabic',
              fontSize: 19,
              color: Colors.black,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
      ],
    ),
  );
}
