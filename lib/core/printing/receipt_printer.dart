import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:esc_pos_printer/esc_pos_printer.dart';
import 'package:esc_pos_utils/esc_pos_utils.dart';

import 'package:pos_supermarket/core/printing/goods_receipt_print_widget.dart';
import 'package:pos_supermarket/core/printing/receipt_widget.dart';
import 'package:pos_supermarket/core/printing/report_receipt_widget.dart';
import 'package:pos_supermarket/core/printing/shift_z_report_widget.dart';
import 'package:pos_supermarket/core/printing/stocktake_print_widget.dart';
import 'package:pos_supermarket/core/printing/windows_raw_printer.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';

class ReceiptData {
  final String storeName;
  final String? storeAddress;
  final String? storePhone;
  final int invoiceId;
  final List<ReceiptLine> lines;
  final int subtotal;
  final int discount;
  final int total;
  final int amountReceived;
  final int change;
  final String paymentMethod;
  final DateTime createdAt;
  final String? cashierName;
  final bool isReturn;
  final String? returnReason;
  final List<ReceiptLine> returnedLines;
  final String? barcode;
  final int invoiceNumber;

  const ReceiptData({
    required this.storeName,
    this.storeAddress,
    this.storePhone,
    required this.invoiceId,
    required this.lines,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    this.amountReceived = 0,
    this.change = 0,
    required this.paymentMethod,
    required this.createdAt,
    this.cashierName,
    this.isReturn = false,
    this.returnReason,
    this.returnedLines = const [],
    this.barcode,
    this.invoiceNumber = 0,
  });
}

class ReceiptLine {
  final String name;
  final int qtyUnits;
  final int qtyGrams;
  final int unitPrice;
  final int lineTotal;

  const ReceiptLine({
    required this.name,
    this.qtyUnits = 0,
    this.qtyGrams = 0,
    required this.unitPrice,
    required this.lineTotal,
  });
}

class ShiftReportInvoice {
  final int id;
  final int total;
  final DateTime createdAt;

  const ShiftReportInvoice({
    required this.id,
    required this.total,
    required this.createdAt,
  });
}

class ShiftReportReturn {
  final int id;
  final int totalValue;
  final DateTime createdAt;

  const ShiftReportReturn({
    required this.id,
    required this.totalValue,
    required this.createdAt,
  });
}

class ShiftReportGoodsReceipt {
  final int id;
  final int totalCost;
  final bool fromDrawer;
  final DateTime createdAt;

  const ShiftReportGoodsReceipt({
    required this.id,
    required this.totalCost,
    required this.fromDrawer,
    required this.createdAt,
  });
}

class ShiftReportData {
  final String storeName;
  final String? storeAddress;
  final String? storePhone;
  final int shiftId;
  final int? shiftNumber;
  final String? cashierName;
  final DateTime openedAt;
  final DateTime closedAt;
  final int openingFloat;
  final List<ShiftReportInvoice> invoices;
  final List<ShiftReportReturn> returns;
  final List<ShiftReportGoodsReceipt> goodsReceipts;
  final int drawerDeductions;
  final int expectedCash;

  const ShiftReportData({
    required this.storeName,
    this.storeAddress,
    this.storePhone,
    required this.shiftId,
    this.shiftNumber,
    this.cashierName,
    required this.openedAt,
    required this.closedAt,
    required this.openingFloat,
    required this.invoices,
    required this.returns,
    required this.goodsReceipts,
    required this.drawerDeductions,
    required this.expectedCash,
  });
}

class ReceiptPrinter {
  Generator? _cachedGen;

  Future<Generator> _getGenerator() async {
    if (_cachedGen == null) {
      final profile = await CapabilityProfile.load();
      _cachedGen = Generator(PaperSize.mm80, profile);
    }
    return _cachedGen!;
  }

  Future<String?> printReceipt(
    ReceiptData data, {
    String? printerHost,
    int printerPort = 9100,
    String? printerName,
  }) async {
    if (printerName != null && printerName.isNotEmpty) {
      return printToWindowsPrinter(printerName, data);
    }
    if (printerHost == null || printerHost.isEmpty) {
      return 'لم يتم تحديد طابعة';
    }

    try {
      final profile = await CapabilityProfile.load();
      final printer = NetworkPrinter(PaperSize.mm80, profile);

      final result = await printer.connect(printerHost, port: printerPort);
      if (result != PosPrintResult.success) {
        return 'فشل الاتصال بالطابعة: ${result.msg}';
      }

      _buildTextReceipt(printer, data);

      printer.cut();
      printer.disconnect();
      return null;
    } catch (e) {
      return 'خطأ في الطباعة: $e';
    }
  }

  void _buildTextReceipt(NetworkPrinter printer, ReceiptData data) {
    printer.reset();

    printer.text(
      data.storeName,
      styles: PosStyles(
        bold: true,
        align: PosAlign.center,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    printer.emptyLines(1);

    if (data.storeAddress != null && data.storeAddress!.isNotEmpty) {
      printer.text(
        data.storeAddress!,
        styles: const PosStyles(align: PosAlign.center),
      );
    }
    if (data.storePhone != null && data.storePhone!.isNotEmpty) {
      printer.text(
        'هاتف: ${data.storePhone}',
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    printer.hr();
    final displayNumber = data.invoiceNumber > 0
        ? data.invoiceNumber
        : data.invoiceId;
    printer.text(
      'فاتورة #$displayNumber',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    printer.text(
      '${data.createdAt.year}/${_p2(data.createdAt.month)}/${_p2(data.createdAt.day)}   ${_p2(data.createdAt.hour)}:${_p2(data.createdAt.minute)}',
      styles: const PosStyles(align: PosAlign.center),
    );
    if (data.cashierName != null) {
      printer.text(
        'الكاشير: ${data.cashierName}',
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    printer.emptyLines(1);
    printer.barcode(
      Barcode.code128('{B${data.barcode ?? data.invoiceId}'.split('')),
    );
    printer.emptyLines(1);
    printer.hr();

    printer.row([
      PosColumn(text: 'المنتج', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'الكمية',
        width: 2,
        styles: const PosStyles(bold: true, align: PosAlign.center),
      ),
      PosColumn(
        text: 'السعر',
        width: 2,
        styles: const PosStyles(bold: true, align: PosAlign.right),
      ),
      PosColumn(
        text: 'المجموع',
        width: 2,
        styles: const PosStyles(bold: true, align: PosAlign.right),
      ),
    ]);
    printer.hr();

    for (final line in data.lines) {
      final qtyStr = line.qtyUnits > 0
          ? '${line.qtyUnits}'
          : '${(line.qtyGrams / 1000).toStringAsFixed(3)}كجم';
      printer.row([
        PosColumn(text: line.name, width: 6),
        PosColumn(
          text: qtyStr,
          width: 2,
          styles: const PosStyles(align: PosAlign.center),
        ),
        PosColumn(
          text: MoneyUtils.formatInvoice(line.unitPrice),
          width: 2,
          styles: const PosStyles(align: PosAlign.right),
        ),
        PosColumn(
          text: MoneyUtils.formatInvoice(line.lineTotal),
          width: 2,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    printer.hr();

    printer.row([
      PosColumn(
        text: 'المجموع الفرعي:',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: '${MoneyUtils.formatInvoice(data.subtotal)} ج.م',
        width: 6,
        styles: const PosStyles(bold: true, align: PosAlign.right),
      ),
    ]);

    if (data.discount > 0) {
      printer.row([
        PosColumn(text: 'الخصم:', width: 6),
        PosColumn(
          text: '-${MoneyUtils.formatInvoice(data.discount)} ج.م',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    printer.row([
      PosColumn(
        text: 'الإجمالي:',
        width: 6,
        styles: const PosStyles(bold: true, height: PosTextSize.size2),
      ),
      PosColumn(
        text: '${MoneyUtils.formatInvoice(data.total)} ج.م',
        width: 6,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
          height: PosTextSize.size2,
        ),
      ),
    ]);

    printer.hr();

    printer.emptyLines(1);
    final payMethod = data.paymentMethod == 'cash' ? 'نقداً' : 'بطاقة';
    printer.text(
      'الدفعة: $payMethod',
      styles: const PosStyles(align: PosAlign.center),
    );

    printer.emptyLines(2);
    printer.text(
      'شكراً لزيارتكم!',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    printer.emptyLines(2);
  }

  // ── Windows raw printing ────────────────────────────────────

  static const int _lineW = 48;

  Future<String?> printToWindowsPrinter(
    String printerName,
    ReceiptData data,
  ) async {
    try {
      final bytes = _buildRawReceipt(data);
      return _rawToWindowsPrinter(printerName, bytes);
    } catch (e) {
      return 'Failed to build receipt: $e';
    }
  }

  Uint8List _buildRawReceipt(ReceiptData data) {
    final b = <int>[];

    void cmd(List<int> c) => b.addAll(c);
    void lf([int n = 1]) {
      for (var i = 0; i < n; i++) b.add(0x0A);
    }

    void align(int a) => cmd([0x1B, 0x61, a]);
    void bold(bool on) => cmd([0x1B, 0x45, on ? 1 : 0]);
    void dbl(bool on) => cmd([0x1D, 0x21, on ? 0x11 : 0x00]);

    void txt(String s) => b.addAll(utf8.encode(s));
    void txtln(String s) {
      txt(s);
      lf();
    }

    void hr() {
      txt('=' * _lineW);
      lf();
    }

    void lineFull(String left, String right) {
      b.addAll(utf8.encode(left));
      final pad = _lineW - left.length - right.length;
      if (pad > 0) b.addAll(List.filled(pad, 0x20));
      b.addAll(utf8.encode(right));
      lf();
    }

    cmd([0x1B, 0x40]); // ESC @  reset
    cmd([0x1B, 0x74, 0x20]); // ESC t 32  set code page to CP720 (Arabic)
    cmd([0x1B, 0x32]); // ESC 2  restore line spacing

    align(1);
    bold(true);
    dbl(true);
    txtln(data.storeName);
    bold(false);
    dbl(false);
    lf();
    if (data.storeAddress?.isNotEmpty == true) {
      align(1);
      txtln(data.storeAddress!);
    }
    if (data.storePhone?.isNotEmpty == true) {
      align(1);
      txtln('هاتف: ${data.storePhone}');
    }

    align(0);
    hr();

    align(1);
    bold(true);
    txtln(
      'فاتورة #${data.invoiceNumber > 0 ? data.invoiceNumber : data.invoiceId}',
    );
    bold(false);
    final dt = data.createdAt;
    txtln(
      '${dt.year}/${_p2(dt.month)}/${_p2(dt.day)}   ${_p2(dt.hour)}:${_p2(dt.minute)}',
    );
    if (data.cashierName?.isNotEmpty == true)
      txtln('الكاشير: ${data.cashierName}');

    lf();
    align(1);
    final invId = (data.barcode ?? data.invoiceId.toString());
    cmd([0x1D, 0x6B, 0x49, invId.length]);
    cmd(invId.codeUnits);
    lf(2);

    align(0);
    hr();

    bold(true);
    lineFull('المنتج', 'الكمية    السعر    المجموع');
    bold(false);
    hr();

    for (final line in data.lines) {
      final qtyStr = line.qtyUnits > 0
          ? '${line.qtyUnits}'
          : '${(line.qtyGrams / 1000).toStringAsFixed(3)}كجم';
      final unitStr = MoneyUtils.formatInvoice(line.unitPrice);
      final totalStr = MoneyUtils.formatInvoice(line.lineTotal);
      final detail = '$qtyStr*$unitStr=$totalStr ج.م';
      final avail = _lineW - detail.length - 1;
      final maxName = avail > 2 ? avail - 2 : 0;
      final name = line.name.length > avail && maxName > 0
          ? '${line.name.substring(0, maxName)}..'
          : line.name;
      b.addAll(utf8.encode(name));
      b.add(0x20);
      b.addAll(utf8.encode(detail));
      lf();
    }

    hr();

    align(0);
    lineFull(
      'المجموع الفرعي:',
      '${MoneyUtils.formatInvoice(data.subtotal)} ج.م',
    );

    if (data.discount > 0) {
      lineFull('الخصم:', '-${MoneyUtils.formatInvoice(data.discount)} ج.م');
    }

    bold(true);
    dbl(true);
    lineFull('الإجمالي:', '${MoneyUtils.formatInvoice(data.total)} ج.م');
    bold(false);
    dbl(false);

    hr();

    lf();
    align(1);
    final payMethod = data.paymentMethod == 'cash' ? 'نقداً' : 'بطاقة';
    txtln('الدفعة: $payMethod');

    lf(2);
    bold(true);
    txtln('شكراً لزيارتكم!');
    bold(false);
    lf(3);

    cmd([0x1D, 0x56, 0x00]);

    return Uint8List.fromList(b);
  }

  // ── Image-based receipt printing (ESC/POS raster, GS v 0) ────────────────

  /// Renders [data] as a Flutter widget → 1-bpp bitmap → ESC/POS raster,
  /// then sends to the Windows printer [printerName].
  /// Returns null on success, or an error string.
  Future<String?> printReceiptAsImage(
    BuildContext context,
    String printerName,
    ReceiptData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        ReceiptWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();

      final escBytes = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: data.paymentMethod == 'cash',
      );
      return _rawToWindowsPrinter(printerName, escBytes);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  Future<String?> printShiftReportAsImage(
    BuildContext context,
    String printerName,
    ShiftReportData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        ShiftReportWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();

      final escBytes = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: false,
      );
      return _rawToWindowsPrinter(printerName, escBytes);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  /// Prints a goods-receipt slip (إذن استلام بضاعة).
  Future<String?> printGoodsReceiptAsImage(
    BuildContext context,
    String printerName,
    GoodsReceiptPrintData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        GoodsReceiptPrintWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();
      final esc = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: false,
      );
      return _rawToWindowsPrinter(printerName, esc);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  /// Prints a shift Z-report (تقرير الوردية).
  Future<String?> printShiftZReportAsImage(
    BuildContext context,
    String printerName,
    ShiftZReportData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        ShiftZReportWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();
      final esc = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: false,
      );
      return _rawToWindowsPrinter(printerName, esc);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  /// Prints a comprehensive report receipt (thermal).
  Future<String?> printReportAsImage(
    BuildContext context,
    String printerName,
    ReportReceiptData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        ReportReceiptWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();
      final esc = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: false,
      );
      return _rawToWindowsPrinter(printerName, esc);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  /// Prints a stocktake variance report.
  Future<String?> printStocktakeAsImage(
    BuildContext context,
    String printerName,
    StocktakePrintData data,
  ) async {
    try {
      final image = await _renderWidget(
        context,
        StocktakePrintWidget(data: data),
        kReceiptWidthPx,
      );
      final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
      image.dispose();
      final esc = _buildRasterEscPos(
        imageData: bytes,
        widthBytes: widthBytes,
        heightPx: heightPx,
        cashDrawer: false,
      );
      return _rawToWindowsPrinter(printerName, esc);
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  /// Off-screen render of [widget] at exactly [width] logical pixels wide.
  ///
  /// Waits [_kRenderFrames] frames to ensure Flutter fully completes layout
  /// AND paint before capturing — complex widgets (many lines) need more than
  /// one frame.
  static const int _kRenderFrames = 4;

  Future<ui.Image> _renderWidget(
    BuildContext context,
    Widget widget,
    double width,
  ) async {
    final key = GlobalKey();

    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -20000,
        top: -20000,
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            width: width,
            child: RepaintBoundary(key: key, child: widget),
          ),
        ),
      ),
    );

    final overlay = Overlay.of(context);
    overlay.insert(entry);

    // Wait multiple frames: first inserts and schedules layout, subsequent
    // frames complete painting (especially for tall/complex widget trees).
    await _waitFrames(_kRenderFrames);

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    entry.remove();
    return image;
  }

  /// Waits for [count] consecutive post-frame callbacks.
  Future<void> _waitFrames(int count) {
    if (count <= 0) return Future.value();
    final c = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _waitFrames(count - 1);
      c.complete();
    });
    return c.future;
  }

  /// Convert [ui.Image] to a packed 1-bpp bitmap (MSB = leftmost pixel).
  /// Black pixel (gray < 128) → bit 1.  White → bit 0.
  Future<({Uint8List bytes, int widthBytes, int heightPx})> _imageTo1bpp(
    ui.Image image,
  ) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) throw Exception('toByteData returned null');

    final w = image.width;
    final h = image.height;
    final widthBytes = (w + 7) ~/ 8;
    final out = Uint8List(widthBytes * h);

    for (var y = 0; y < h; y++) {
      for (var xb = 0; xb < widthBytes; xb++) {
        var byte = 0;
        for (var bit = 0; bit < 8; bit++) {
          final x = xb * 8 + bit;
          if (x < w) {
            final idx = (y * w + x) * 4;
            final r = byteData.getUint8(idx);
            final g = byteData.getUint8(idx + 1);
            final b = byteData.getUint8(idx + 2);
            final gray = (0.299 * r + 0.587 * g + 0.114 * b).round();
            if (gray < 128) byte |= (0x80 >> bit);
          }
        }
        out[y * widthBytes + xb] = byte;
      }
    }

    return (bytes: out, widthBytes: widthBytes, heightPx: h);
  }

  /// Build the full ESC/POS byte sequence: reset + raster image (chunked) + cut.
  ///
  /// Splits tall images into [_kChunkLines]-line chunks so each `GS v 0`
  /// command stays within the printer's internal buffer (≈ 48 KB per chunk).
  static const int _kChunkLines = 400;

  Uint8List _buildRasterEscPos({
    required Uint8List imageData,
    required int widthBytes,
    required int heightPx,
    bool cashDrawer = false,
  }) {
    final b = <int>[];

    // ESC @ — reset printer
    b.addAll([0x1B, 0x40]);

    // Cash drawer pulse on pin 2 (only on cash payment)
    if (cashDrawer) {
      b.addAll([0x1B, 0x70, 0x00, 0x19, 0xFA]);
    }

    // Send image in vertical chunks to avoid overflowing printer buffer.
    // GS v 0 — raster bit image (normal density)
    // 1D 76 30 m xL xH yL yH [data]
    var y = 0;
    while (y < heightPx) {
      final chunkH = (y + _kChunkLines > heightPx)
          ? heightPx - y
          : _kChunkLines;
      final offset = y * widthBytes;
      final length = chunkH * widthBytes;

      b.addAll([
        0x1D, 0x76, 0x30,
        0x00, // m = 0 (normal density, 1x)
        widthBytes & 0xFF, // xL
        (widthBytes >> 8) & 0xFF, // xH
        chunkH & 0xFF, // yL
        (chunkH >> 8) & 0xFF, // yH
      ]);
      b.addAll(imageData.sublist(offset, offset + length));

      y += chunkH;
    }

    // Feed 3 lines then partial cut with feed
    b.addAll([0x1B, 0x64, 0x03]); // ESC d 3  — feed 3 lines
    b.addAll([0x1D, 0x56, 0x42, 0x00]); // GS V B 0 — partial cut

    return Uint8List.fromList(b);
  }

  Future<String?> printRawBytes(
    Uint8List bytes, {
    String? printerHost,
    int printerPort = 9100,
    String? printerName,
  }) async {
    if (printerName != null && printerName.isNotEmpty) {
      return _rawToWindowsPrinter(printerName, bytes);
    }
    if (printerHost == null || printerHost.isEmpty) {
      return 'لم يتم تحديد طابعة';
    }
    try {
      final socket = await Socket.connect(
        printerHost,
        printerPort,
        timeout: const Duration(seconds: 5),
      );
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return null;
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }

  static String _p2(int n) => n.toString().padLeft(2, '0');

  // ── Windows raw printer ──────────────────────────────────────

  /// Sends [bytes] straight to [printerName] via a direct WinSpool FFI call
  /// (near-instant). Falls back to the old PowerShell/C#-compile path only
  /// if the direct call itself throws — kept as a safety net, not the
  /// normal path.
  Future<String?> _rawToWindowsPrinter(
    String printerName,
    Uint8List bytes,
  ) async {
    try {
      return sendRawBytesToWindowsPrinter(printerName, bytes);
    } catch (_) {
      return _rawToWindowsPrinterViaPowerShell(printerName, bytes);
    }
  }

  Future<String?> _rawToWindowsPrinterViaPowerShell(
    String printerName,
    Uint8List bytes,
  ) async {
    try {
      final tempDir = await Directory.systemTemp.createTemp('pos_');
      final binFile = File('${tempDir.path}\\receipt.bin');
      final scriptFile = File('${tempDir.path}\\print.ps1');
      await binFile.writeAsBytes(bytes);

      final safePath = binFile.path.replaceAll('\\', '/');
      final safePrinter = printerName.replaceAll('"', '`"');

      await scriptFile.writeAsString(
        '﻿'
                '\$ErrorActionPreference = "Stop"\n'
                '\$printerName = "$safePrinter"\n'
                '\$filePath = "$safePath"\n'
                // Strategy 1: compile C# with csc.exe (always available with .NET Framework 4.x)
                r'''
$csc = "${env:windir}\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if (Test-Path $csc) {
  $cs = [System.IO.Path]::GetTempFileName() + ".cs"
  $exe = [System.IO.Path]::GetTempFileName() + ".exe"
@"
using System;using System.IO;using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential,CharSet=CharSet.Ansi)]class D{
[MarshalAs(UnmanagedType.LPStr)]public string a;
[MarshalAs(UnmanagedType.LPStr)]public string b;
[MarshalAs(UnmanagedType.LPStr)]public string c;}
class P{
[DllImport("winspool.Drv")]static extern bool OpenPrinter(string n,out IntPtr h,IntPtr p);
[DllImport("winspool.Drv")]static extern bool ClosePrinter(IntPtr h);
[DllImport("winspool.Drv")]static extern int StartDocPrinter(IntPtr h,int l,D d);
[DllImport("winspool.Drv")]static extern bool EndDocPrinter(IntPtr h);
[DllImport("winspool.Drv")]static extern bool StartPagePrinter(IntPtr h);
[DllImport("winspool.Drv")]static extern bool EndPagePrinter(IntPtr h);
[DllImport("winspool.Drv")]static extern bool WritePrinter(IntPtr h,IntPtr p,int c,out int w);
static void Main(string[] a){var d=File.ReadAllBytes(a[0]);IntPtr h;
if(!OpenPrinter(a[1],out h,IntPtr.Zero)){System.Console.Error.WriteLine("E1");System.Environment.Exit(1);}
int di=StartDocPrinter(h,1,new D{a="Receipt",c="RAW"});
if(di==0){System.Console.Error.WriteLine("E2");System.Environment.Exit(1);}
if(!StartPagePrinter(h)){System.Console.Error.WriteLine("E3");System.Environment.Exit(1);}
var p=Marshal.AllocHGlobal(d.Length);Marshal.Copy(d,0,p,d.Length);int w;
if(!WritePrinter(h,p,d.Length,out w)||w!=d.Length){Marshal.FreeHGlobal(p);System.Console.Error.WriteLine("E4:"+w);System.Environment.Exit(1);}
Marshal.FreeHGlobal(p);
if(!EndPagePrinter(h)){System.Console.Error.WriteLine("E5");System.Environment.Exit(1);}
if(!EndDocPrinter(h)){System.Console.Error.WriteLine("E6");System.Environment.Exit(1);}
System.Console.Error.WriteLine("OK:"+d.Length);
if(!ClosePrinter(h)){System.Console.Error.WriteLine("E7");}
"@ | Set-Content $cs -Encoding ASCII
  & $csc /nologo /target:exe /out:$exe $cs /nowarn:0169,0649 2>&1
  if ($LASTEXITCODE -eq 0) {
    & $exe $filePath $printerName
    $ec = $LASTEXITCODE; Remove-Item $cs,$exe -ErrorAction SilentlyContinue
    if ($ec -eq 0) { exit 0 }
  } else { Remove-Item $cs -ErrorAction SilentlyContinue }
}
''' +
            // Strategy 2: Add-Type as last resort
            r'''
Add-Type -Language CSharp @"
using System;using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential,CharSet=CharSet.Ansi)]
public class D{[MarshalAs(UnmanagedType.LPStr)]public string a;[MarshalAs(UnmanagedType.LPStr)]public string b;[MarshalAs(UnmanagedType.LPStr)]public string c;}
public class RP{[DllImport("winspool.Drv")]public static extern bool OpenPrinter(string n,out IntPtr h,IntPtr p);
[DllImport("winspool.Drv")]public static extern bool ClosePrinter(IntPtr h);
[DllImport("winspool.Drv")]public static extern int StartDocPrinter(IntPtr h,int l,D d);
[DllImport("winspool.Drv")]public static extern bool EndDocPrinter(IntPtr h);
[DllImport("winspool.Drv")]public static extern bool StartPagePrinter(IntPtr h);
[DllImport("winspool.Drv")]public static extern bool EndPagePrinter(IntPtr h);
[DllImport("winspool.Drv")]public static extern bool WritePrinter(IntPtr h,IntPtr p,int c,out int w);}
"@
$b = [System.IO.File]::ReadAllBytes($filePath)
$h = [IntPtr]::Zero
if (-not [RP]::OpenPrinter($printerName,[ref]$h,[IntPtr]::Zero)) { throw "OpenPrinter" }
$di = New-Object D; $di.a="Receipt"; $di.c="RAW"
if ([RP]::StartDocPrinter($h,1,$di) -eq 0) { throw "StartDocPrinter" }
if (-not [RP]::StartPagePrinter($h)) { throw "StartPagePrinter" }
$ptr = [Runtime.InteropServices.Marshal]::AllocHGlobal($b.Length)
[Runtime.InteropServices.Marshal]::Copy($b,0,$ptr,$b.Length)
$w=0
if (-not [RP]::WritePrinter($h,$ptr,$b.Length,[ref]$w)) { throw "WritePrinter" }
[Runtime.InteropServices.Marshal]::FreeHGlobal($ptr)
if (-not [RP]::EndPagePrinter($h)) { throw "EndPagePrinter" }
if (-not [RP]::EndDocPrinter($h)) { throw "EndDocPrinter" }
[RP]::ClosePrinter($h) | Out-Null
''',
      );

      final result = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        scriptFile.path,
      ], runInShell: true);

      try {
        await binFile.delete();
      } catch (_) {}
      try {
        await scriptFile.delete();
      } catch (_) {}
      try {
        await tempDir.delete();
      } catch (_) {}

      if (result.exitCode != 0) {
        final stderr = (result.stderr as String).trim();
        final stdout = (result.stdout as String).trim();
        return 'فشل الطباعة: ${stderr.isNotEmpty ? stderr : stdout}';
      }
      return null;
    } catch (e) {
      return 'فشل الطباعة: $e';
    }
  }
}
