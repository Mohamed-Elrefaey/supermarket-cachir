import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/inventory/widgets/supermarket_action_sheets.dart';
import 'package:pos_supermarket/features/inventory/widgets/transfer_bottom_sheet.dart';
import 'package:pos_supermarket/features/pos/dialogs/goods_receiving_dialog.dart';

class StockroomProductCard extends ConsumerWidget {
  final ProductWithBalance pwb;

  const StockroomProductCard({super.key, required this.pwb});

  bool get _isCarton =>
      pwb.product.type != 'weight' &&
      hasCartonConcept(pwb.product.piecesPerCarton);

  /// Whether the detail section (divider + price/value rows) has anything
  /// worth showing. Hides the whole block when everything would be zero.
  bool get _hasDetailRows =>
      _isCarton || pwb.product.costPrice > 0 || pwb.stockValue > 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = pwb.product;
    final stockStatus = pwb.stockStatus;
    final expiryStatus = pwb.expiryStatus;
    final qtyColor = _qtyColor(stockStatus);
    final isOutOfStock = stockStatus == StockStatus.outOfStock;
    final isUntracked = product.type == 'weight' && !product.tracksInventory;

    return Container(
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(
          color: isOutOfStock
              ? VelocityColors.outlineVariant
              : _borderColor(stockStatus, expiryStatus),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 4),
          Text(
            product.nameAr,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onSurface,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            product.type == 'weight' && product.scaleCode != null
                ? '⚖️ كود ميزان: ${int.tryParse(product.scaleCode!)?.toString() ?? product.scaleCode!}'
                : 'كود: ${product.sku}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: VelocityColors.outline,
              fontFamily: 'NotoSansArabic',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              color: isOutOfStock
                  ? VelocityColors.errorContainer.withAlpha(51)
                  : VelocityColors.secondaryContainer.withAlpha(51),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 13,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'الكمية في المخزن',
                      style: TextStyle(
                        fontSize: 11,
                        color: VelocityColors.onSurfaceVariant,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isCarton
                      ? CartonBreakdown(
                          totalPieces: pwb.quantityUnits,
                          piecesPerCarton: product.piecesPerCarton!,
                        ).formatted
                      : pwb.displayQty,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: qtyColor,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                if (_isCarton)
                  Text(
                    '(${pwb.quantityUnits} قطعة إجمالي)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: VelocityColors.onSurfaceVariant,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _StatusBadge(stockStatus: stockStatus, expiryStatus: expiryStatus),
          if (_hasDetailRows) ...[
            Divider(height: 16, color: VelocityColors.outlineVariant),
            if (_isCarton) _row('الكرتونة:', '${product.piecesPerCarton} قطعة'),
            if (product.costPrice > 0)
              _row(
                product.type == 'weight'
                    ? 'سعر التكلفة للكيلو:'
                    : _isCarton
                    ? 'سعر التكلفة/قطعة:'
                    : 'سعر التكلفة:',
                '${MoneyUtils.formatInvoice(product.costPrice)} ج.م',
              ),
            if (_isCarton && product.costPrice > 0)
              _row(
                'سعر الكرتونة:',
                '${MoneyUtils.formatInvoice(cartonCost(product.piecesPerCarton!, product.costPrice))} ج.م',
              ),
            if (pwb.stockValue > 0)
              _row(
                'قيمة المخزون:',
                '${MoneyUtils.formatInvoice(pwb.stockValue)} ج.م',
              ),
          ],
          if (product.lowStockThreshold != null &&
              product.lowStockThreshold! > 0) ...[
            const SizedBox(height: 6),
            _StockBar(ratio: pwb.stockFillRatio),
          ],
          const Spacer(),
          if (!isUntracked)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isOutOfStock
                        ? null
                        : () => _openDamage(context, ref),
                    icon: const Icon(Icons.report_problem_outlined, size: 13),
                    label: const Text(
                      'تالف',
                      style: TextStyle(
                        fontSize: 10,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VelocityColors.error,
                      side: BorderSide(color: VelocityColors.errorContainer),
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isOutOfStock
                        ? () => _openReceiving(context, ref)
                        : () => _showTransfer(context, ref),
                    icon: Icon(
                      isOutOfStock ? Icons.add_box_outlined : Icons.arrow_back,
                      size: 13,
                    ),
                    label: Text(
                      isOutOfStock ? 'استلام' : 'للماركت',
                      style: const TextStyle(
                        fontSize: 10,
                        fontFamily: 'NotoSansArabic',
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isOutOfStock
                          ? VelocityColors.primaryContainer
                          : VelocityColors.secondary,
                      foregroundColor: isOutOfStock
                          ? VelocityColors.onPrimary
                          : VelocityColors.onSecondary,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _openReceiving(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => GoodsReceivingDialog(
        onSuccess: (msg) {
          ref.read(inventoryRefreshProvider.notifier).state++;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: VelocityColors.secondary,
              ),
            );
          }
        },
      ),
    );
  }

  void _openDamage(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DamageBottomSheet(
        supermarketPwb: pwb,
        location: AppConstants.stockroomLocation,
        locationLabel: 'المخزن',
        onSuccess: (msg) {
          ref.read(inventoryRefreshProvider.notifier).state++;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: VelocityColors.secondary,
              ),
            );
          }
        },
      ),
    );
  }

  void _showTransfer(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => TransferBottomSheet(
        stockroomPwb: pwb,
        onSuccess: (msg) {
          ref.read(inventoryRefreshProvider.notifier).state++;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: VelocityColors.secondary,
              ),
            );
          }
        },
      ),
    );
  }

  Color _borderColor(StockStatus s, ExpiryStatus e) {
    if (e == ExpiryStatus.expired) return VelocityColors.onSurfaceVariant;
    if (e == ExpiryStatus.veryNearExpiry) return VelocityColors.error;
    if (e == ExpiryStatus.nearExpiry) return VelocityColors.tertiaryFixedDim;
    if (s == StockStatus.outOfStock) return VelocityColors.errorContainer;
    if (s == StockStatus.low) return VelocityColors.tertiaryFixed;
    return VelocityColors.outlineVariant;
  }

  Color _qtyColor(StockStatus s) => switch (s) {
    StockStatus.outOfStock => VelocityColors.error,
    StockStatus.low => VelocityColors.tertiaryFixedDim,
    StockStatus.available => VelocityColors.secondary,
  };

  static Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFamily: 'IBM Plex Mono',
          ),
        ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  final StockStatus stockStatus;
  final ExpiryStatus expiryStatus;
  const _StatusBadge({required this.stockStatus, required this.expiryStatus});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = _badge();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
          fontFamily: 'NotoSansArabic',
        ),
      ),
    );
  }

  (String, Color, Color) _badge() {
    if (expiryStatus == ExpiryStatus.expired) {
      return (
        'منتهي الصلاحية',
        VelocityColors.primaryContainer,
        VelocityColors.onPrimary,
      );
    }
    if (expiryStatus == ExpiryStatus.veryNearExpiry) {
      return (
        'قارب الانتهاء',
        VelocityColors.errorContainer,
        VelocityColors.error,
      );
    }
    if (expiryStatus == ExpiryStatus.nearExpiry) {
      return (
        'قارب الانتهاء',
        VelocityColors.tertiaryFixed,
        VelocityColors.tertiaryFixedDim,
      );
    }
    return switch (stockStatus) {
      StockStatus.available => (
        'متاح',
        VelocityColors.secondaryContainer,
        VelocityColors.onSecondaryContainer,
      ),
      StockStatus.low => (
        'منخفض',
        VelocityColors.tertiaryFixed,
        VelocityColors.tertiaryFixedDim,
      ),
      StockStatus.outOfStock => (
        'نفد',
        VelocityColors.errorContainer,
        VelocityColors.error,
      ),
    };
  }
}

class _StockBar extends StatelessWidget {
  final double ratio;
  const _StockBar({required this.ratio});

  @override
  Widget build(BuildContext context) {
    Color c;
    if (ratio > 0.5) {
      c = VelocityColors.secondary;
    } else if (ratio > 0.2) {
      c = VelocityColors.tertiaryFixedDim;
    } else {
      c = VelocityColors.error;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: ratio,
        minHeight: 4,
        backgroundColor: VelocityColors.outlineVariant,
        valueColor: AlwaysStoppedAnimation<Color>(c),
      ),
    );
  }
}
