import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';

class VelocityDataTable extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final Widget? header;
  final Widget? footer;
  final double columnSpacing;
  final bool showCheckboxColumn;

  const VelocityDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.header,
    this.footer,
    this.columnSpacing = 28,
    this.showCheckboxColumn = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: header,
            ),
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                // Fill the actual available width (the table lives inside the
                // content area already, so no nav offset to subtract).
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    VelocityColors.surfaceContainerLow,
                  ),
                  headingTextStyle: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                  dataTextStyle: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    color: VelocityColors.onSurface,
                    fontSize: 14,
                  ),
                  columnSpacing: columnSpacing,
                  dataRowMinHeight: 48,
                  dataRowMaxHeight: 64,
                  dividerThickness: 0.6,
                  showCheckboxColumn: showCheckboxColumn,
                  columns: columns,
                  rows: rows,
                ),
              ),
            ),
          ),
          if (footer != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: VelocityColors.surfaceContainerLow,
                border: Border(
                  top: BorderSide(color: VelocityColors.outlineVariant),
                ),
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}
