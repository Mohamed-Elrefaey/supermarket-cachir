import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

final receiptPrinterProvider = Provider<ReceiptPrinter>(
  (_) => ReceiptPrinter(),
);

/// Reachability check for the saved printer.
///
/// The print stack is stateless (a fresh PowerShell process per job), so there
/// is no persistent USB handle whose "connected" status we can ask. Instead we
/// poll the OS printer list every 15 seconds and report whether the configured
/// printer name still appears in it — which is what `Get-Printer` would tell
/// the operator anyway. Tap-to-refresh in the UI invalidates the stream.
///
/// Emits `false` when no printer is configured.
final printerStatusProvider = StreamProvider.autoDispose<bool>((ref) async* {
  // Re-evaluate whenever the chosen printer changes.
  final portName = ref.watch(settingsProvider.select((s) => s.printerPort));
  if (portName.isEmpty) {
    yield false;
    return;
  }

  Future<bool> check() async {
    try {
      final printers = await getWindowsPrinters();
      return printers.contains(portName);
    } catch (_) {
      return false;
    }
  }

  // Emit an immediate value so the UI doesn't sit in loading state.
  yield await check();

  // Re-check every 15s while there is a listener.
  final timer = Stream.periodic(const Duration(seconds: 15));
  await for (final _ in timer) {
    yield await check();
  }
});

Future<List<String>> getWindowsPrinters() async {
  // Try Get-Printer first (Windows 8+ / Server 2012+, no admin needed)
  try {
    final r1 = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      r'Get-Printer | Select-Object -ExpandProperty Name',
    ]);
    if (r1.exitCode == 0) {
      final names = (r1.stdout as String)
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (names.isNotEmpty) return names;
    }
  } catch (_) {}

  // Fallback: WMI without offline filter
  try {
    final r2 = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      r'Get-WmiObject Win32_Printer | Select-Object -ExpandProperty Name',
    ]);
    if (r2.exitCode == 0) {
      return (r2.stdout as String)
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
  } catch (_) {}

  // Last resort: wmic
  try {
    final r3 = await Process.run('wmic', [
      'printer',
      'get',
      'Name',
      '/format:list',
    ]);
    if (r3.exitCode == 0) {
      return (r3.stdout as String)
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.startsWith('Name='))
          .map((s) => s.substring(5).trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
  } catch (_) {}

  return [];
}

final availablePrintersProvider = FutureProvider<List<String>>((ref) async {
  return getWindowsPrinters();
});
