import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/printing/label_widget.dart';

class LabelPrinter {
  /// Print [count] copies of labels for [data] on [printerName].
  /// Returns null on success, or an error string.
  Future<String?> printLabels({
    required BuildContext context,
    required String printerName,
    required LabelData data,
    required int count,
  }) async {
    try {
      for (var i = 0; i < count; i++) {
        final image = await _renderWidget(
          context,
          LabelWidget(data: data),
          kLabelWidthPx,
        );
        final (:bytes, :widthBytes, :heightPx) = await _imageTo1bpp(image);
        image.dispose();

        final escBytes = _buildRasterEscPos(
          imageData: bytes,
          widthBytes: widthBytes,
          heightPx: heightPx,
        );
        final err = await _rawToWindowsPrinter(printerName, escBytes);
        if (err != null) return err;
      }
      return null;
    } catch (e) {
      return 'فشل طباعة الليبل: $e';
    }
  }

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

    final rendered = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) => rendered.complete());
    await rendered.future;

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    entry.remove();
    return image;
  }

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

  Uint8List _buildRasterEscPos({
    required Uint8List imageData,
    required int widthBytes,
    required int heightPx,
  }) {
    final b = <int>[];

    b.addAll([0x1B, 0x40]);

    b.addAll([
      0x1D,
      0x76,
      0x30,
      0x00,
      widthBytes & 0xFF,
      (widthBytes >> 8) & 0xFF,
      heightPx & 0xFF,
      (heightPx >> 8) & 0xFF,
    ]);
    b.addAll(imageData);

    b.addAll([0x1B, 0x64, 0x03]);
    b.addAll([0x1D, 0x56, 0x42, 0x00]);

    return Uint8List.fromList(b);
  }

  Future<String?> _rawToWindowsPrinter(
    String printerName,
    Uint8List bytes,
  ) async {
    try {
      final tempDir = await Directory.systemTemp.createTemp('pos_');
      final binFile = File('${tempDir.path}\\label.bin');
      final scriptFile = File('${tempDir.path}\\print.ps1');
      await binFile.writeAsBytes(bytes);

      final safePath = binFile.path.replaceAll('\\', '/');
      final safePrinter = printerName.replaceAll('"', '`"');

      await scriptFile.writeAsString(
        '﻿'
        '\$printerName = "$safePrinter"\n'
        '\$filePath = "$safePath"\n'
        r'''
Add-Type -Language CSharp @"
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
public class DocInfo {
    [MarshalAs(UnmanagedType.LPStr)] public string pDocName;
    [MarshalAs(UnmanagedType.LPStr)] public string pOutputFile;
    [MarshalAs(UnmanagedType.LPStr)] public string pDataType;
}
public class RawPrint {
    [DllImport("winspool.Drv", EntryPoint="OpenPrinterA", SetLastError=true)]
    public static extern bool OpenPrinter(string n, out IntPtr h, IntPtr pd);
    [DllImport("winspool.Drv", EntryPoint="ClosePrinter")]
    public static extern bool ClosePrinter(IntPtr h);
    [DllImport("winspool.Drv", EntryPoint="StartDocPrinterA", SetLastError=true)]
    public static extern int StartDocPrinter(IntPtr h, int l, DocInfo d);
    [DllImport("winspool.Drv", EntryPoint="EndDocPrinter")]
    public static extern bool EndDocPrinter(IntPtr h);
    [DllImport("winspool.Drv", EntryPoint="StartPagePrinter")]
    public static extern bool StartPagePrinter(IntPtr h);
    [DllImport("winspool.Drv", EntryPoint="EndPagePrinter")]
    public static extern bool EndPagePrinter(IntPtr h);
    [DllImport("winspool.Drv", EntryPoint="WritePrinter", SetLastError=true)]
    public static extern bool WritePrinter(IntPtr h, IntPtr p, int c, out int w);
}
"@
$bytes = [System.IO.File]::ReadAllBytes($filePath)
$ptr = [System.Runtime.InteropServices.Marshal]::AllocHGlobal($bytes.Length)
[System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $ptr, $bytes.Length)
$h = [IntPtr]::Zero
if (-not [RawPrint]::OpenPrinter($printerName, [ref]$h, [IntPtr]::Zero)) {
    throw "Cannot open printer: $printerName"
}
$di = New-Object DocInfo
$di.pDocName = "Label"
$di.pDataType = "RAW"
[RawPrint]::StartDocPrinter($h, 1, $di) | Out-Null
[RawPrint]::StartPagePrinter($h) | Out-Null
$w = 0
[RawPrint]::WritePrinter($h, $ptr, $bytes.Length, [ref]$w) | Out-Null
[RawPrint]::EndPagePrinter($h) | Out-Null
[RawPrint]::EndDocPrinter($h) | Out-Null
[RawPrint]::ClosePrinter($h) | Out-Null
[System.Runtime.InteropServices.Marshal]::FreeHGlobal($ptr)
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

final labelPrinterProvider = Provider<LabelPrinter>((_) => LabelPrinter());
