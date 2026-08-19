import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

// Keep the existing key so current users retain their saved preference.
const _kAppDarkModeKey = 'pos_dark_mode';

/// Controls dark mode for the whole application. The preference is persisted
/// so the cashier, admin pages and dialogs use the same mode after restarts.
class AppDarkModeNotifier extends StateNotifier<bool> {
  final AppDatabase _db;

  AppDarkModeNotifier(this._db) : super(false) {
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await (_db.select(
        _db.appSettings,
      )..where((s) => s.key.equals(_kAppDarkModeKey))).getSingleOrNull();
      if (row?.value == 'true') state = true;
    } catch (_) {}
  }

  Future<void> toggle() async {
    state = !state;
    try {
      final value = state ? 'true' : 'false';
      final existing = await (_db.select(
        _db.appSettings,
      )..where((s) => s.key.equals(_kAppDarkModeKey))).getSingleOrNull();
      if (existing == null) {
        await _db
            .into(_db.appSettings)
            .insert(
              AppSettingsCompanion.insert(key: _kAppDarkModeKey, value: value),
            );
      } else {
        await (_db.update(_db.appSettings)
              ..where((s) => s.key.equals(_kAppDarkModeKey)))
            .write(AppSettingsCompanion(value: Value(value)));
      }
    } catch (_) {}
  }
}

final appDarkModeProvider = StateNotifierProvider<AppDarkModeNotifier, bool>((
  ref,
) {
  return AppDarkModeNotifier(ref.watch(databaseProvider));
});

/// Backward-compatible alias for existing POS widgets.
final posDarkModeProvider = appDarkModeProvider;
