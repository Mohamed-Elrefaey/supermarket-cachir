import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

/// Handles auto-closing a shift that was left open by a crash/forced exit
/// (detected on the next startup), and the admin-gated "resume" of such a
/// shift. No cart state is persisted — resume only reopens the shift itself.
class ShiftRecoveryService {
  final AppDatabase _db;
  ShiftRecoveryService(this._db);

  /// Expected cash for a shift: opening float + sales − drawer purchases.
  /// Mirrors the calculation used by the normal manual close.
  Future<int> _expectedCash(Shift shift) async {
    final invoices = await (_db.select(
      _db.invoices,
    )..where((i) => i.shiftId.equals(shift.id))).get();
    final salesTotal = invoices.fold<int>(0, (s, i) => s + i.total);

    final drawerReceipts =
        await (_db.select(_db.goodsReceipts)..where(
              (r) =>
                  r.fromDrawer.equals(true) &
                  r.createdAt.isBiggerThanValue(shift.openedAt),
            ))
            .get();
    final drawerDeductions = drawerReceipts.fold<int>(
      0,
      (s, r) => s + r.totalCost,
    );

    return shift.openingFloat + salesTotal - drawerDeductions;
  }

  /// If a shift was left `open` (no clean close ran), close it now using the
  /// expected cash as the declared cash, mark it resumable, and return it so
  /// the caller can print a Z-report. Returns null if nothing was orphaned.
  Future<Shift?> autoCloseOrphanOpenShift() async {
    final open =
        await (_db.select(_db.shifts)
              ..where((s) => s.status.equals('open'))
              ..orderBy([(s) => OrderingTerm.desc(s.id)])
              ..limit(1))
            .getSingleOrNull();
    if (open == null) return null;

    final expected = await _expectedCash(open);
    await (_db.update(_db.shifts)..where((s) => s.id.equals(open.id))).write(
      ShiftsCompanion(
        closedAt: Value(DateTime.now()),
        declaredCash: Value(expected), // no human present → assume match
        expectedCash: Value(expected),
        variance: const Value(0),
        status: const Value('closed'),
        closeReason: const Value('auto_crash_recovery'),
        wasAutoClosedAndCanResume: const Value(true),
      ),
    );

    return (_db.select(
      _db.shifts,
    )..where((s) => s.id.equals(open.id))).getSingleOrNull();
  }

  /// The most recent auto-closed shift that is still resumable, if any.
  Future<Shift?> getResumableShift() {
    return (_db.select(_db.shifts)
          ..where((s) => s.wasAutoClosedAndCanResume.equals(true))
          ..orderBy([(s) => OrderingTerm.desc(s.id)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Permanently lock a shift from being resumed (cashier opened a new one).
  Future<void> markUnresumable(int shiftId) async {
    await (_db.update(_db.shifts)..where((s) => s.id.equals(shiftId))).write(
      const ShiftsCompanion(wasAutoClosedAndCanResume: Value(false)),
    );
  }

  /// Reopen a previously auto-closed shift: revert to `open`, clear the close
  /// fields, and mark it no longer resumable. Original openedAt / cashierName /
  /// openingFloat are untouched, and prior invoices stay attached to it.
  Future<void> resumeShift(int shiftId) async {
    await (_db.update(_db.shifts)..where((s) => s.id.equals(shiftId))).write(
      const ShiftsCompanion(
        status: Value('open'),
        closedAt: Value(null),
        declaredCash: Value(null),
        expectedCash: Value(null),
        variance: Value(null),
        closeReason: Value(null),
        wasAutoClosedAndCanResume: Value(false),
      ),
    );
  }
}

final shiftRecoveryServiceProvider = Provider<ShiftRecoveryService>(
  (ref) => ShiftRecoveryService(ref.watch(databaseProvider)),
);
