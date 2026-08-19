import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';

/// A simple tabular report payload handed to the export service by each tab.
class ReportTable {
  final String sheetName;
  final List<String> headers;
  final List<List<String>> rows;
  const ReportTable({
    required this.sheetName,
    required this.headers,
    required this.rows,
  });
}

class ReportExportService {
  /// Writes [tables] into one `.xlsx` workbook (one sheet each) and prompts
  /// the user for a save location. Returns the saved path, or null if the
  /// user cancelled. PDF export is intentionally NOT implemented here —
  /// it needs the `printing` + `pdf` packages which are not in pubspec.
  Future<String?> exportToExcel({
    required String fileName,
    required List<ReportTable> tables,
  }) async {
    final excel = Excel.createExcel();

    for (var t = 0; t < tables.length; t++) {
      final table = tables[t];
      final sheet = excel[table.sheetName];

      // Header row (bold).
      for (var c = 0; c < table.headers.length; c++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
        );
        cell.value = TextCellValue(table.headers[c]);
        cell.cellStyle = CellStyle(bold: true);
      }
      // Data rows.
      for (var r = 0; r < table.rows.length; r++) {
        final row = table.rows[r];
        for (var c = 0; c < row.length; c++) {
          sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r + 1))
              .value = TextCellValue(
            row[c],
          );
        }
      }
    }

    // Excel.createExcel() always seeds a default "Sheet1" — drop it if unused.
    if (excel.sheets.containsKey('Sheet1') &&
        !tables.any((t) => t.sheetName == 'Sheet1')) {
      excel.delete('Sheet1');
    }

    final bytes = excel.encode();
    if (bytes == null) return null;

    // Desktop: saveFile returns the chosen path; we write the bytes ourselves.
    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: 'حفظ التقرير',
      fileName: '$fileName.xlsx',
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    if (savePath == null) return null;

    final path = savePath.toLowerCase().endsWith('.xlsx')
        ? savePath
        : '$savePath.xlsx';
    await File(path).writeAsBytes(bytes);
    return path;
  }
}
