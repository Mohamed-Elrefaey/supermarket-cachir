import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';

/// A titled card panel used across report tabs.
class ReportPanel extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const ReportPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Centered empty-state for a report tab.
class ReportEmpty extends StatelessWidget {
  final String message;
  final IconData icon;
  const ReportEmpty({
    super.key,
    required this.message,
    this.icon = Icons.bar_chart,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: VelocityColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

/// Equal-height row of summary cards (uses IntrinsicHeight so stretched
/// Expanded children behave inside an unbounded ListView).
Widget reportCardsRow(List<Widget> cards) {
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: cards[i]),
        ],
      ],
    ),
  );
}

/// Standard headed DataTable wrapped for horizontal scroll.
class ReportTableView extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  const ReportTableView({super.key, required this.columns, required this.rows});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          VelocityColors.surfaceContainerLow,
        ),
        columnSpacing: 24,
        columns: columns,
        rows: rows,
      ),
    );
  }
}
