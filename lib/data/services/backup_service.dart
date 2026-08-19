import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

/// Metadata about one backup file on disk.
class BackupInfo {
  final File file;
  final DateTime date;
  final int sizeBytes;
  const BackupInfo({
    required this.file,
    required this.date,
    required this.sizeBytes,
  });

  String get sizeLabel {
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (sizeBytes >= 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$sizeBytes B';
  }
}

/// Backup / restore of the SQLite database file.
///
/// Restore is **staged**: the chosen file is copied to a `.restore.pending`
/// file and applied on the next startup *before* the DB is opened — this avoids
/// fighting the Windows file lock held by the live connection.
class BackupService {
  /// DB handle is only needed for JSON export/import. The .db-file helpers and
  /// the static [applyPendingRestore] work without it (they run at startup).
  final AppDatabase? _db;
  const BackupService([this._db]);

  static const String _dbFileName = 'superpos.db';
  static const String _pendingName = 'superpos.restore.pending';

  // ── JSON backup / restore ──────────────────────────────────────────────────

  /// Serialize every table to a pretty JSON string (full snapshot).
  Future<String> buildJsonBackup() async {
    final db = _db!;
    final tableRows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name NOT LIKE 'sqlite_%' AND name != 'sqlite_sequence'",
        )
        .get();
    final tables = <String, dynamic>{};
    for (final t in tableRows) {
      final name = t.read<String>('name');
      final rows = await db.customSelect('SELECT * FROM "$name"').get();
      tables[name] = rows.map((r) => r.data).toList();
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'SuperCachir',
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': tables,
    });
  }

  /// Replace ALL data with the contents of a JSON backup string.
  /// Returns an error message, or null on success. The caller should restart
  /// the app afterwards so every provider reloads.
  Future<String?> restoreFromJsonString(String jsonStr) async {
    final db = _db!;
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map || decoded['tables'] is! Map) {
        return 'ملف غير صالح — ليس نسخة احتياطية من البرنامج';
      }
      final tables = (decoded['tables'] as Map).cast<String, dynamic>();
      if (!tables.containsKey('products') || !tables.containsKey('invoices')) {
        return 'الملف لا يحتوي على بيانات البرنامج المتوقعة';
      }
      // FK is off by default on this connection; safe to wipe + reinsert.
      // A single batch runs all statements atomically in one transaction.
      await db.customStatement('PRAGMA foreign_keys = OFF');
      await db.batch((batch) {
        for (final name in tables.keys) {
          batch.customStatement('DELETE FROM "$name"');
        }
        for (final entry in tables.entries) {
          final name = entry.key;
          for (final row in (entry.value as List)) {
            final m = (row as Map).cast<String, dynamic>();
            if (m.isEmpty) continue;
            final cols = m.keys.toList();
            final colSql = cols.map((c) => '"$c"').join(',');
            final ph = List.filled(cols.length, '?').join(',');
            batch.customStatement(
              'INSERT INTO "$name" ($colSql) VALUES ($ph)',
              cols.map((c) => m[c]).toList(),
            );
          }
        }
      });
      return null;
    } catch (e) {
      return 'فشل الاستعادة: $e';
    }
  }

  /// The live DB file path (same rule as the Drift connection opener).
  Future<File> _dbFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _dbFileName));
  }

  Future<File> _pendingFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _pendingName));
  }

  /// `%APPDATA%\MarketPOS\backups` (matches the installer). Falls back to the
  /// app-support dir if APPDATA isn't set.
  Future<Directory> backupDir() async {
    final appData = Platform.environment['APPDATA'];
    final base = appData != null && appData.isNotEmpty
        ? Directory(p.join(appData, 'MarketPOS', 'backups'))
        : Directory(
            p.join((await getApplicationSupportDirectory()).path, 'backups'),
          );
    if (!base.existsSync()) base.createSync(recursive: true);
    return base;
  }

  /// Copy the DB file into the backup folder. Returns the created file.
  Future<File> createBackup() async {
    final db = await _dbFile();
    final dir = await backupDir();
    final stamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final target = File(p.join(dir.path, 'backup_$stamp.db'));
    if (db.existsSync()) {
      await db.copy(target.path);
    }
    return target;
  }

  /// Backup on startup, then keep only the most recent [keepLast].
  Future<void> autoBackupOnStartup({int keepLast = 7}) async {
    try {
      await createBackup();
      await _prune(keepLast);
    } catch (_) {
      // Never block startup on a backup failure.
    }
  }

  Future<void> _prune(int keepLast) async {
    final backups = await listBackups();
    for (var i = keepLast; i < backups.length; i++) {
      try {
        await backups[i].file.delete();
      } catch (_) {}
    }
  }

  /// Most-recent-first list of available backups.
  Future<List<BackupInfo>> listBackups() async {
    final dir = await backupDir();
    if (!dir.existsSync()) return const [];
    final list =
        dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.db'))
            .map((f) {
              final stat = f.statSync();
              return BackupInfo(
                file: f,
                date: stat.modified,
                sizeBytes: stat.size,
              );
            })
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Validate that [file] is a usable SQLite DB containing our core tables.
  bool isValidBackup(File file) {
    if (!file.existsSync()) return false;
    Database? db;
    try {
      db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      final rows = db.select(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('users','products','invoices')",
      );
      return rows.length >= 3;
    } catch (_) {
      return false;
    } finally {
      db?.dispose();
    }
  }

  /// Stage a restore: validates the file and copies it to the pending slot.
  /// The actual swap happens on next launch via [applyPendingRestore].
  /// Returns an error string, or null on success.
  Future<String?> stageRestore(File backupFile) async {
    if (!isValidBackup(backupFile)) {
      return 'الملف المحدد ليس نسخة احتياطية صالحة';
    }
    try {
      final pending = await _pendingFile();
      await backupFile.copy(pending.path);
      return null;
    } catch (e) {
      return 'تعذّر تجهيز الاستعادة: $e';
    }
  }

  /// Called at startup BEFORE the DB is opened. If a staged restore exists,
  /// swap it over the live DB file. Returns true if a restore was applied.
  static Future<bool> applyPendingRestore() async {
    final dir = await getApplicationDocumentsDirectory();
    final pending = File(p.join(dir.path, _pendingName));
    if (!pending.existsSync()) return false;
    final dbFile = File(p.join(dir.path, _dbFileName));
    try {
      await pending.copy(dbFile.path);
      await pending.delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);
