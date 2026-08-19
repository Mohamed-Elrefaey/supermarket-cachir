import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';

class VelocityTopBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  const VelocityTopBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: bottom != null ? 112 : 64,
      decoration: const BoxDecoration(color: VelocityColors.primaryContainer),
      child: Column(
        children: [
          SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: VelocityColors.surfaceContainerHighest.withAlpha(
                        25,
                      ),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: VelocityColors.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'متصل',
                          style: TextStyle(
                            color: VelocityColors.onPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'NotoSansArabic',
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actions != null) ...[
                    const SizedBox(width: 8),
                    ...actions!,
                  ],
                  const Spacer(),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: VelocityColors.onPrimary,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.menu, color: VelocityColors.onPrimary, size: 24),
                ],
              ),
            ),
          ),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }
}
