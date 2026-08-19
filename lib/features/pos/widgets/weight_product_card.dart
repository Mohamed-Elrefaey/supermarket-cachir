import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';

class WeightProductCard extends StatelessWidget {
  final Product product;
  final int availableGrams; // net of cart
  final VoidCallback onTap;

  const WeightProductCard({
    super.key,
    required this.product,
    required this.availableGrams,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tracked = product.tracksInventory;
    final isOut = tracked && availableGrams <= 0;
    final codeDisplay = product.scaleCode != null
        ? '⚖️ ${(int.tryParse(product.scaleCode!)?.toString()) ?? product.scaleCode!}'
        : product.sku;

    return Material(
      color: VelocityColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isOut
                  ? const Color(0xFFFCA5A5)
                  : VelocityColors.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tracked
                      ? VelocityColors.secondaryContainer
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  tracked ? Icons.scale_outlined : Icons.receipt_long_outlined,
                  size: 20,
                  color: tracked
                      ? VelocityColors.onSecondaryContainer
                      : VelocityColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.nameAr,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: VelocityColors.onSurface,
                              fontFamily: 'NotoSansArabic',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tracked
                                ? const Color(0xFFD1FAE5)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            tracked ? '📦' : '🧾',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      codeDisplay,
                      style: TextStyle(
                        fontSize: 11,
                        color: VelocityColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'سعر الكيلو: ${MoneyUtils.formatInvoice(product.sellPrice)} ج.م',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (tracked)
                          Text(
                            'المتاح: ${(availableGrams / 1000).toStringAsFixed(3)} كجم',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isOut
                                  ? VelocityColors.error
                                  : VelocityColors.secondary,
                            ),
                          )
                        else
                          Text(
                            'بدون تتبع مخزون',
                            style: TextStyle(
                              fontSize: 12,
                              color: VelocityColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isOut)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'نفد',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: VelocityColors.error,
                    ),
                  ),
                )
              else
                Icon(
                  Icons.chevron_left,
                  color: VelocityColors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
