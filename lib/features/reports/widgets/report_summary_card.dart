import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';

/// A summary metric card with an optional period-comparison line.
class ReportSummaryCard extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String label;
  final String value;

  /// Percentage change vs. the previous equivalent period. Null hides the
  /// comparison row. When [higherIsBetter] is false (e.g. returns, waste),
  /// the colour logic is inverted.
  final double? changePercent;
  final bool higherIsBetter;

  /// Optional secondary line shown instead of a comparison (e.g. "16.8% من الإجمالي").
  final String? subtitle;

  const ReportSummaryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.changePercent,
    this.higherIsBetter = true,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (iconColor ?? VelocityColors.secondary).withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: iconColor ?? VelocityColors.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: VelocityColors.onSurface,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11,
                color: VelocityColors.onSurfaceVariant,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ] else if (changePercent != null) ...[
            const SizedBox(height: 4),
            _ChangeRow(percent: changePercent!, higherIsBetter: higherIsBetter),
          ],
        ],
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  final double percent;
  final bool higherIsBetter;
  const _ChangeRow({required this.percent, required this.higherIsBetter});

  @override
  Widget build(BuildContext context) {
    final up = percent >= 0;
    final good = higherIsBetter ? up : !up;
    final color = percent == 0
        ? VelocityColors.onSurfaceVariant
        : (good ? VelocityColors.secondary : VelocityColors.error);
    return Row(
      children: [
        Icon(
          up ? Icons.arrow_upward : Icons.arrow_downward,
          size: 12,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(
          '${percent.abs().toStringAsFixed(1)}%',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        const SizedBox(width: 4),
        Text(
          'عن الفترة السابقة',
          style: TextStyle(
            fontSize: 10,
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ],
    );
  }
}
