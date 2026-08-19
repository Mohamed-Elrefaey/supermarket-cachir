/// Time helpers pinned to Egypt local time (توقيت مصر), independent of how the
/// machine's own clock/timezone is configured.
///
/// Egypt is UTC+02:00 in winter and observes DST (UTC+03:00) from the last
/// Friday of April to the last Thursday of October (the rule reinstated in
/// 2023). Expiry checks are day-granular, so the one-hour DST boundary never
/// changes a result — but we handle it anyway so the wall-clock is correct.
class TimeUtils {
  TimeUtils._();

  // ── Optional manual date/time override (app-internal only) ────────────────
  // When the owner sets a manual date from Settings, [_overrideBase] holds the
  // chosen moment and [_overrideAnchorReal] the real wall-clock instant it was
  // anchored, so the manual clock keeps ticking forward from that point.
  static DateTime? _overrideBase;
  static DateTime? _overrideAnchorReal;

  /// Enables/updates the manual clock. Pass null to clear it (use the device
  /// clock). [anchorReal] is the real instant the override was set — persist it
  /// so the manual clock survives restarts without jumping.
  static void setOverride(DateTime? base, {DateTime? anchorReal}) {
    _overrideBase = base;
    _overrideAnchorReal = base == null ? null : (anchorReal ?? DateTime.now());
  }

  static bool get hasOverride => _overrideBase != null;

  /// "Now" — the manual clock if an override is active, otherwise Egypt
  /// wall-clock time. Returned as a local-flagged [DateTime] so it composes
  /// with the local `expiryDate` values stored in the DB.
  static DateTime egyptNow() {
    final base = _overrideBase;
    final anchor = _overrideAnchorReal;
    if (base != null && anchor != null) {
      // Manual clock ticks forward from the anchor by real elapsed time.
      final elapsed = DateTime.now().difference(anchor);
      final n = base.add(elapsed);
      return DateTime(n.year, n.month, n.day, n.hour, n.minute, n.second);
    }
    final utc = DateTime.now().toUtc();
    final offsetHours = _isEgyptDst(utc) ? 3 : 2;
    final e = utc.add(Duration(hours: offsetHours));
    // Rebuild as a plain (local-flagged) DateTime carrying the Egypt fields.
    return DateTime(e.year, e.month, e.day, e.hour, e.minute, e.second);
  }

  /// Egypt DST window: last Friday of April → last Thursday of October.
  static bool _isEgyptDst(DateTime utc) {
    final y = utc.year;
    final start = _lastWeekdayOfMonth(y, 4, DateTime.friday);
    final end = _lastWeekdayOfMonth(y, 10, DateTime.thursday);
    final today = DateTime.utc(utc.year, utc.month, utc.day);
    return !today.isBefore(start) && !today.isAfter(end);
  }

  /// The date of the last [weekday] (DateTime.monday..sunday) in [month]/[year].
  static DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
    // Day 0 of next month = last day of this month.
    final lastDay = DateTime.utc(year, month + 1, 0);
    final diff = (lastDay.weekday - weekday + 7) % 7;
    return lastDay.subtract(Duration(days: diff));
  }
}
