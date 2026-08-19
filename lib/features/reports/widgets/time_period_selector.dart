import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/features/reports/model/report_period.dart';
import 'package:pos_supermarket/features/reports/providers/reports_providers.dart';

/// Sticky filter bar shared by every report tab. Reads/writes
/// [reportPeriodProvider]. Optional [onExportExcel] / [onPrint] callbacks
/// render the export/print buttons when provided.
class TimePeriodSelector extends ConsumerWidget {
  final Future<void> Function()? onExportExcel;
  final Future<void> Function()? onPrint;

  const TimePeriodSelector({super.key, this.onExportExcel, this.onPrint});

  static final _fmt = DateFormat('d MMMM yyyy', 'ar');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(reportPeriodProvider);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(color: VelocityColors.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month,
                size: 18,
                color: VelocityColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Text(
                'الفترة:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final kind in PeriodKind.values)
                      _PeriodChip(
                        label: periodKindLabels[kind]!,
                        active: period.kind == kind,
                        onTap: () => _select(context, ref, kind),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'الفترة الحالية: ${_fmt.format(period.from)} → '
                '${_fmt.format(period.to.subtract(const Duration(days: 1)))}',
                style: TextStyle(
                  fontSize: 12,
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              if (onExportExcel != null)
                _ExportBtn(
                  icon: Icons.table_chart_outlined,
                  label: 'تصدير Excel',
                  color: const Color(0xFF166534),
                  onTap: onExportExcel!,
                ),
              if (onPrint != null) ...[
                const SizedBox(width: 8),
                _ExportBtn(
                  icon: Icons.print_outlined,
                  label: 'طباعة',
                  color: const Color(0xFF1D4ED8),
                  onTap: onPrint!,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    PeriodKind kind,
  ) async {
    if (kind != PeriodKind.custom) {
      ref.read(reportPeriodProvider.notifier).state = ReportPeriod.preset(kind);
      return;
    }

    // Custom: let the user choose a single day or a date range.
    final mode = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('فترة مخصصة'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'day'),
            child: const Row(
              children: [
                Icon(Icons.today, size: 20),
                SizedBox(width: 12),
                Text('يوم محدد'),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'range'),
            child: const Row(
              children: [
                Icon(Icons.date_range, size: 20),
                SizedBox(width: 12),
                Text('فترة زمنية (من - إلى)'),
              ],
            ),
          ),
        ],
      ),
    );
    if (mode == null || !context.mounted) return;

    final now = DateTime.now();
    final notifier = ref.read(reportPeriodProvider.notifier);

    if (mode == 'day') {
      final day = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(now.year - 3),
        lastDate: now,
        locale: const Locale('ar'),
        helpText: 'اختر اليوم',
      );
      if (day == null) return;
      final start = DateTime(day.year, day.month, day.day);
      notifier.state = ReportPeriod(
        kind: PeriodKind.custom,
        from: start,
        to: start.add(const Duration(days: 1)),
      );
    } else {
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 3),
        lastDate: now,
        locale: const Locale('ar'),
        helpText: 'اختر الفترة',
      );
      if (picked == null) return;
      notifier.state = ReportPeriod(
        kind: PeriodKind.custom,
        from: DateTime(picked.start.year, picked.start.month, picked.start.day),
        to: DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
        ).add(const Duration(days: 1)),
      );
    }
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PeriodChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? VelocityColors.secondaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: active
                ? VelocityColors.secondaryContainer
                : VelocityColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active
                ? VelocityColors.onSecondaryContainer
                : VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

class _ExportBtn extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Future<void> Function() onTap;
  const _ExportBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ExportBtn> createState() => _ExportBtnState();
}

class _ExportBtnState extends State<_ExportBtn> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                await widget.onTap();
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
      icon: _busy
          ? SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: widget.color,
              ),
            )
          : Icon(widget.icon, size: 16, color: widget.color),
      label: Text(widget.label, style: TextStyle(color: widget.color)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: BorderSide(color: widget.color.withAlpha(80)),
      ),
    );
  }
}
