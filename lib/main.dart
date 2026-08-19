import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/services/backup_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Single-instance mutex — lets the Inno Setup installer detect a running
  //    instance (AppMutex=MarketPOSMutex) and block install/uninstall.
  _createAppMutex();

  // 2. Apply any staged restore BEFORE the DB connection opens, then take a
  //    fresh startup backup (keeping the last 7).
  await BackupService.applyPendingRestore();
  await BackupService().autoBackupOnStartup(keepLast: 7);

  runApp(const ProviderScope(child: SuperPOSApp()));
}

/// Creates a named Win32 mutex and intentionally leaks the handle for the
/// process lifetime so external tools (the installer) can detect us.
/// Bound directly from kernel32 to avoid win32-package symbol differences.
void _createAppMutex() {
  if (!Platform.isWindows) return;
  try {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final createMutexW = kernel32
        .lookupFunction<
          IntPtr Function(Pointer<Void>, Int32, Pointer<Utf16>),
          int Function(Pointer<Void>, int, Pointer<Utf16>)
        >('CreateMutexW');
    final name = 'MarketPOSMutex'.toNativeUtf16();
    try {
      createMutexW(nullptr, 0, name); // handle kept until process exit
    } finally {
      malloc.free(name); // the name copy can be freed; the handle stays
    }
  } catch (_) {
    // Mutex is best-effort (installer convenience) — never block startup.
  }
}
