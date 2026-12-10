import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

const bool _demoMode = bool.fromEnvironment('DEMO_MODE');

/// DOC_INFO_1W — used by StartDocPrinterW to describe the print job.
final class _DocInfo1W extends Struct {
  external Pointer<Utf16> pDocName;
  external Pointer<Utf16> pOutputFile;
  external Pointer<Utf16> pDatatype;
}

/// Sends raw (already-formatted ESC/POS) bytes straight to a Windows printer
/// via `winspool.drv` (the same Win32 spooler API `RAW` datatype jobs use),
/// called directly through FFI — no external process, no on-the-fly
/// compilation. This is what used to be done by spawning PowerShell to
/// compile a throwaway C# program on every single print, which is what
/// caused the multi-second lag per receipt. Returns null on success, or an
/// Arabic error string on failure.
String? sendRawBytesToWindowsPrinter(String printerName, Uint8List bytes) {
  if (_demoMode) return null;
  final winspool = DynamicLibrary.open('winspool.drv');

  final openPrinterW = winspool
      .lookupFunction<
        Int32 Function(Pointer<Utf16>, Pointer<IntPtr>, Pointer<Void>),
        int Function(Pointer<Utf16>, Pointer<IntPtr>, Pointer<Void>)
      >('OpenPrinterW');
  final closePrinter = winspool
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'ClosePrinter',
      );
  final startDocPrinterW = winspool
      .lookupFunction<
        Uint32 Function(IntPtr, Uint32, Pointer<_DocInfo1W>),
        int Function(int, int, Pointer<_DocInfo1W>)
      >('StartDocPrinterW');
  final endDocPrinter = winspool
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'EndDocPrinter',
      );
  final startPagePrinter = winspool
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'StartPagePrinter',
      );
  final endPagePrinter = winspool
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'EndPagePrinter',
      );
  final writePrinter = winspool
      .lookupFunction<
        Int32 Function(IntPtr, Pointer<Uint8>, Uint32, Pointer<Uint32>),
        int Function(int, Pointer<Uint8>, int, Pointer<Uint32>)
      >('WritePrinter');

  final hPrinterPtr = malloc<IntPtr>();
  final printerNamePtr = printerName.toNativeUtf16();
  Pointer<Utf16>? docNamePtr;
  Pointer<Utf16>? dataTypePtr;
  Pointer<_DocInfo1W>? docInfo;
  Pointer<Uint8>? dataPtr;
  Pointer<Uint32>? writtenPtr;
  var hPrinter = 0;

  try {
    if (openPrinterW(printerNamePtr, hPrinterPtr, nullptr) == 0) {
      return 'تعذر فتح الطابعة "$printerName"';
    }
    hPrinter = hPrinterPtr.value;

    docNamePtr = 'Receipt'.toNativeUtf16();
    dataTypePtr = 'RAW'.toNativeUtf16();
    docInfo = malloc<_DocInfo1W>();
    docInfo.ref
      ..pDocName = docNamePtr
      ..pOutputFile = nullptr
      ..pDatatype = dataTypePtr;

    if (startDocPrinterW(hPrinter, 1, docInfo) == 0) {
      return 'فشل بدء مستند الطباعة';
    }
    if (startPagePrinter(hPrinter) == 0) {
      return 'فشل بدء صفحة الطباعة';
    }

    dataPtr = malloc<Uint8>(bytes.length);
    dataPtr.asTypedList(bytes.length).setAll(0, bytes);
    writtenPtr = malloc<Uint32>();

    final wrote = writePrinter(hPrinter, dataPtr, bytes.length, writtenPtr);
    final writtenCount = writtenPtr.value;

    endPagePrinter(hPrinter);
    endDocPrinter(hPrinter);

    if (wrote == 0 || writtenCount != bytes.length) {
      return 'فشل إرسال البيانات إلى الطابعة';
    }
    return null;
  } catch (e) {
    return 'فشل الطباعة: $e';
  } finally {
    if (hPrinter != 0) closePrinter(hPrinter);
    malloc.free(printerNamePtr);
    malloc.free(hPrinterPtr);
    if (docNamePtr != null) malloc.free(docNamePtr);
    if (dataTypePtr != null) malloc.free(dataTypePtr);
    if (docInfo != null) malloc.free(docInfo);
    if (dataPtr != null) malloc.free(dataPtr);
    if (writtenPtr != null) malloc.free(writtenPtr);
  }
}
