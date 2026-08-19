import 'package:flutter/foundation.dart';

/// Preset period kinds for the shared time-period selector.
enum PeriodKind { today, week, month, year, custom }

const periodKindLabels = <PeriodKind, String>{
  PeriodKind.today: 'اليوم',
  PeriodKind.week: 'هذا الأسبوع',
  PeriodKind.month: 'هذا الشهر',
  PeriodKind.year: 'هذه السنة',
  PeriodKind.custom: 'فترة مخصصة',
};

/// An inclusive-from / exclusive-to date range plus its kind. Shared across
/// all report tabs. `from <= x < to`.
@immutable
class ReportPeriod {
  final PeriodKind kind;
  final DateTime from;
  final DateTime to;

  const ReportPeriod({
    required this.kind,
    required this.from,
    required this.to,
  });

  /// Build a preset period anchored at [now].
  factory ReportPeriod.preset(PeriodKind kind, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final todayStart = DateTime(n.year, n.month, n.day);
    final endExclusive = todayStart.add(const Duration(days: 1));
    switch (kind) {
      case PeriodKind.today:
        return ReportPeriod(kind: kind, from: todayStart, to: endExclusive);
      case PeriodKind.week:
        // Egyptian week starts Saturday. DateTime.weekday: Sat = 6.
        final daysSinceSat = (n.weekday + 1) % 7; // Sat→0, Sun→1, ... Fri→6
        final satStart = todayStart.subtract(Duration(days: daysSinceSat));
        return ReportPeriod(kind: kind, from: satStart, to: endExclusive);
      case PeriodKind.month:
        return ReportPeriod(
          kind: kind,
          from: DateTime(n.year, n.month),
          to: endExclusive,
        );
      case PeriodKind.year:
        return ReportPeriod(
          kind: kind,
          from: DateTime(n.year),
          to: endExclusive,
        );
      case PeriodKind.custom:
        return ReportPeriod(kind: kind, from: todayStart, to: endExclusive);
    }
  }

  /// The equivalent immediately-preceding period of the same length, used
  /// for "عن الفترة السابقة" comparisons.
  ReportPeriod get previousEquivalent {
    final length = to.difference(from);
    return ReportPeriod(kind: kind, from: from.subtract(length), to: from);
  }

  /// Number of whole days the period spans (min 1).
  int get dayCount {
    final d = to.difference(from).inDays;
    return d < 1 ? 1 : d;
  }

  /// True when the span is short enough to bucket the chart/table by day
  /// rather than by month.
  bool get bucketByDay => dayCount <= 92;

  ReportPeriod copyWith({PeriodKind? kind, DateTime? from, DateTime? to}) =>
      ReportPeriod(
        kind: kind ?? this.kind,
        from: from ?? this.from,
        to: to ?? this.to,
      );

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.kind == kind &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(kind, from, to);
}

/// Signed percentage change helper. Returns null when [previous] is 0
/// (undefined change). +ve = increase.
double? percentChange(num current, num previous) {
  if (previous == 0) return current == 0 ? 0 : null;
  return (current - previous) / previous * 100;
}
