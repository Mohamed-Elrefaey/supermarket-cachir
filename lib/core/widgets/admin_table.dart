import 'package:flutter/material.dart';

/// Shared DataTable wrapper for admin/owner list screens.
/// Provides:
/// - Horizontal scroll for wide tables
/// - Consistent header background + bold text
/// - Striped rows
/// - A surrounding Card with padding so it looks the same everywhere
class AdminDataTable extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final double columnSpacing;
  final double dataRowMinHeight;
  final double dataRowMaxHeight;
  final EdgeInsets margin;

  const AdminDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.columnSpacing = 28,
    this.dataRowMinHeight = 48,
    this.dataRowMaxHeight = 64,
    this.margin = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.of(context).size.width;
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: viewportWidth - margin.horizontal - 16,
          ),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              colors.surfaceContainerHigh,
            ),
            headingTextStyle: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
              fontSize: 13,
            ),
            dataTextStyle: TextStyle(
              fontFamily: 'NotoSansArabic',
              color: colors.onSurface,
              fontSize: 13,
            ),
            columnSpacing: columnSpacing,
            dataRowMinHeight: dataRowMinHeight,
            dataRowMaxHeight: dataRowMaxHeight,
            dividerThickness: 0.6,
            columns: columns,
            rows: rows,
          ),
        ),
      ),
    );
  }
}

/// Standardized empty-state widget used in admin screens.
class AdminEmpty extends StatelessWidget {
  final String message;
  final IconData icon;
  const AdminEmpty({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: colors.outlineVariant),
          const SizedBox(height: 10),
          Text(
            message,
            style: TextStyle(fontSize: 14, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
