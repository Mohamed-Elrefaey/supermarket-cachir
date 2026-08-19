import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/utils/pin_hasher.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

class AuthState {
  final User? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  bool get isLoggedIn => user != null;
  bool get isOwner => user?.role == 'owner';
  bool get isCashier => user?.role == 'cashier';
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AppDatabase _db;

  AuthNotifier(this._db) : super(const AuthState()) {
    _initAsCashier();
  }

  Future<void> _initAsCashier() async {
    try {
      final cashier = await _userByRole('cashier');
      if (cashier != null && mounted) {
        state = AuthState(user: cashier);
      }
    } catch (_) {}
  }

  Future<User?> _userByRole(String role) async {
    final users = await (_db.select(_db.users)).get();
    for (final u in users) {
      if (u.role == role) return u;
    }
    return null;
  }

  /// Elevate to the owner/admin role after a correct PIN. PIN is verified
  /// against the stored SHA-256 hash.
  Future<String?> elevateToOwner(String pin) async {
    try {
      final owner = await _userByRole('owner');
      if (owner == null) return 'لا يوجد حساب إداري';
      if (!PinHasher.verify(pin, owner.pinHash)) {
        return 'رمز PIN خاطئ';
      }
      state = AuthState(user: owner);
      return null;
    } catch (e) {
      return 'خطأ في الدخول: $e';
    }
  }

  Future<void> demoteToCashier() => _initAsCashier();

  /// Change the admin PIN. Returns an error string, or null on success.
  /// Validation lives here so both the dialog and settings reuse it.
  Future<String?> changeAdminPin({
    required String current,
    required String newPin,
    required String confirm,
  }) async {
    final owner = await _userByRole('owner');
    if (owner == null) return 'لا يوجد حساب إداري';
    if (!PinHasher.verify(current, owner.pinHash)) {
      return 'الرمز الحالي غير صحيح';
    }
    if (newPin.length < 4) return 'الرمز يجب أن يكون 4 أرقام على الأقل';
    if (newPin.length > 6) return 'الرمز يجب ألا يتجاوز 6 أرقام';
    if (newPin != confirm) return 'الرمز الجديد غير متطابق';
    if (PinHasher.verify(newPin, owner.pinHash)) {
      return 'الرمز الجديد مطابق للرمز الحالي';
    }

    await (_db.update(_db.users)..where((u) => u.id.equals(owner.id))).write(
      UsersCompanion(pinHash: Value(PinHasher.hash(newPin))),
    );

    // Persist length (for auto-submit) and change date via app_settings.
    await _writeSetting('admin_pin_length', '${newPin.length}');
    await _writeSetting(
      'admin_pin_changed_at',
      DateTime.now().toIso8601String(),
    );
    return null;
  }

  /// Master-recovery reset: sets the admin PIN to the documented default
  /// ('1234') and elevates the session to owner (auto-login). Returns an error
  /// string, or null on success.
  Future<String?> resetAdminPinToDefault() async {
    try {
      final owner = await _userByRole('owner');
      if (owner == null) return 'لا يوجد حساب إداري';
      await (_db.update(_db.users)..where((u) => u.id.equals(owner.id))).write(
        UsersCompanion(pinHash: Value(PinHasher.hash('1234'))),
      );
      await _writeSetting('admin_pin_length', '4');
      await _writeSetting(
        'admin_pin_changed_at',
        DateTime.now().toIso8601String(),
      );
      final refreshed = await _userByRole('owner');
      state = AuthState(user: refreshed);
      return null;
    } catch (e) {
      return 'تعذّر إعادة التعيين: $e';
    }
  }

  Future<void> _writeSetting(String key, String value) async {
    final existing = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    if (existing == null) {
      await _db
          .into(_db.appSettings)
          .insert(AppSettingsCompanion.insert(key: key, value: value));
    } else {
      await (_db.update(_db.appSettings)..where((s) => s.key.equals(key)))
          .write(AppSettingsCompanion(value: Value(value)));
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(databaseProvider));
});

/// The configured admin PIN length (4–6). Drives auto-submit in the gate
/// dialog. Defaults to 4 when unset (the seeded "0000").
final adminPinLengthProvider = FutureProvider<int>((ref) async {
  final db = ref.watch(databaseProvider);
  final row = await (db.select(
    db.appSettings,
  )..where((s) => s.key.equals('admin_pin_length'))).getSingleOrNull();
  return int.tryParse(row?.value ?? '') ?? 4;
});

/// When the admin PIN was last changed (null if never). Shown in settings.
final adminPinChangedAtProvider = FutureProvider<DateTime?>((ref) async {
  final db = ref.watch(databaseProvider);
  final row = await (db.select(
    db.appSettings,
  )..where((s) => s.key.equals('admin_pin_changed_at'))).getSingleOrNull();
  final v = row?.value;
  if (v == null || v.isEmpty) return null;
  return DateTime.tryParse(v);
});
