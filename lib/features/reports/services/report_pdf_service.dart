import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'report_export_service.dart';

const _green = PdfColor.fromInt(0xFF006C49);
const _grey100 = PdfColor.fromInt(0xFFF3F4F6);
const _grey600 = PdfColor.fromInt(0xFF4B5563);

class ReportPdfService {
  /// Generates a PDF and opens it in the user's default PDF viewer.
  Future<void> printReport({
    required String reportTitle,
    required String storeName,
    required String period,
    required List<ReportTable> tables,
  }) async {
    final regularData = await rootBundle.load(
      'assets/fonts/NotoSansArabic-Regular.ttf',
    );
    final boldData = await rootBundle.load(
      'assets/fonts/NotoSansArabic-Bold.ttf',
    );
    final font = pw.Font.ttf(regularData.buffer.asByteData());
    final boldFont = pw.Font.ttf(boldData.buffer.asByteData());

    final theme = pw.ThemeData.withFont(base: font, bold: boldFont);
    final now = DateFormat('yyyy/MM/dd – HH:mm').format(DateTime.now());

    final pdf = pw.Document(theme: theme);

    for (final table in tables) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          textDirection: pw.TextDirection.rtl,
          theme: theme,
          margin: const pw.EdgeInsets.all(32),
          header: (_) => _buildHeader(
            storeName: storeName,
            title: reportTitle,
            subtitle: table.sheetName,
            period: period,
            now: now,
            font: font,
            boldFont: boldFont,
          ),
          footer: (ctx) => _buildFooter(ctx, font),
          build: (_) => [_buildTable(table, font, boldFont)],
        ),
      );
    }

    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final fileName =
        'تقرير_${reportTitle.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes);

    // Open with the OS default PDF viewer (Windows: explorer "file.pdf")
    await Process.start('explorer', [file.path]);
  }

  pw.Widget _buildHeader({
    required String storeName,
    required String title,
    required String subtitle,
    required String period,
    required String now,
    required pw.Font font,
    required pw.Font boldFont,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              storeName,
              style: pw.TextStyle(font: boldFont, fontSize: 18, color: _green),
            ),
            pw.Text(
              now,
              style: pw.TextStyle(font: font, fontSize: 9, color: _grey600),
            ),
          ],
        ),
        pw.SizedBox(height: 2),
        pw.Text(title, style: pw.TextStyle(font: boldFont, fontSize: 13)),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              subtitle,
              style: pw.TextStyle(font: font, fontSize: 10, color: _grey600),
            ),
            pw.Text(
              period,
              style: pw.TextStyle(font: font, fontSize: 9, color: _grey600),
            ),
          ],
        ),
        pw.Divider(color: _green, thickness: 1.5),
        pw.SizedBox(height: 4),
      ],
    );
  }

  pw.Widget _buildFooter(pw.Context ctx, pw.Font font) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'MarketPOS',
          style: pw.TextStyle(font: font, fontSize: 8, color: _grey600),
        ),
        pw.Text(
          'صفحة ${ctx.pageNumber} من ${ctx.pagesCount}',
          style: pw.TextStyle(font: font, fontSize: 8, color: _grey600),
        ),
      ],
    );
  }

  pw.Widget _buildTable(ReportTable table, pw.Font font, pw.Font boldFont) {
    if (table.rows.isEmpty) {
      return pw.Text(
        'لا توجد بيانات',
        style: pw.TextStyle(font: font, fontSize: 11, color: _grey600),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _grey100, width: 0.5),
      columnWidths: {
        for (var i = 0; i < table.headers.length; i++)
          i: const pw.FlexColumnWidth(),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _green),
          children: table.headers
              .map(
                (h) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: pw.Text(
                    h,
                    textDirection: pw.TextDirection.rtl,
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 9,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        ...table.rows.asMap().entries.map((entry) {
          final isOdd = entry.key.isOdd;
          return pw.TableRow(
            decoration: isOdd ? const pw.BoxDecoration(color: _grey100) : null,
            children: entry.value
                .map(
                  (cell) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: pw.Text(
                      cell,
                      textDirection: pw.TextDirection.rtl,
                      style: pw.TextStyle(font: font, fontSize: 8.5),
                    ),
                  ),
                )
                .toList(),
          );
        }),
      ],
    );
  }
}
