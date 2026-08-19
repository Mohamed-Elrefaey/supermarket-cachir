import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/inventory/widgets/supermarket_action_sheets.dart';
import 'package:pos_supermarket/features/inventory/widgets/transfer_bottom_sheet.dart';
import 'package:pos_supermarket/features/pos/dialogs/goods_receiving_dialog.dart';
import 'package:pos_supermarket/features/products/presentation/product_notifier.dart';

/// Table (جدول) rendering of an inventory panel — an alternative to the card
/// grid. Same data and same actions (receiving / transfer / damage), laid out
/// in rows for a denser, spreadsheet-like view.
class InventoryTable extends StatelessWidget {
  final List<ProductWithBalance> items;
  final String location;

  const InventoryTable({
    super.key,
    required this.items,
    required this.location,
  });

  bool get _isStockroom => location == AppConstants.stockroomLocation;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _headerRow(),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: VelocityColors.outlineVariant),
            itemBuilder: (_, i) => _InventoryTableRow(
              key: ValueKey(items[i].product.id),
              pwb: items[i],
              location: location,
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerRow() {
    final style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: VelocityColors.onSurfaceVariant,
      fontFamily: 'NotoSansArabic',
    );
    return Container(
      color: VelocityColors.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('المنتج', style: style)),
          Expanded(
            flex: 2,
            child: Text('الكمية', style: style, textAlign: TextAlign.center),
          ),
          Expanded(
            flex: 2,
            child: Text('الحالة', style: style, textAlign: TextAlign.center),
          ),
          if (!_isStockroom)
            Expanded(
              flex: 2,
              child: Text(
                'سعر البيع',
                style: style,
                textAlign: TextAlign.center,
              ),
            ),
          SizedBox(width: 132, child: Text('إجراءات', style: style)),
        ],
      ),
    );
  }
}

class _InventoryTableRow extends ConsumerWidget {
  final ProductWithBalance pwb;
  final String location;

  const _InventoryTableRow({
    super.key,
    required this.pwb,
    required this.location,
  });

  bool get _isStockroom => location == AppConstants.stockroomLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = pwb.product;
    final status = pwb.stockStatus;
    final isOut = status == StockStatus.outOfStock;
    final isUntracked = product.type == 'weight' && !product.tracksInventory;
    final qtyColor = switch (status) {
      StockStatus.outOfStock => VelocityColors.error,
      StockStatus.low => VelocityColors.tertiaryFixedDim,
      StockStatus.available => VelocityColors.secondary,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          // Name + code
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.nameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurface,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Text(
                  product.type == 'weight' && product.scaleCode != null
                      ? '⚖️ ${int.tryParse(product.scaleCode!)?.toString() ?? product.scaleCode!}'
                      : 'كود: ${product.sku}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: VelocityColors.outline,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          // Quantity
          Expanded(
            flex: 2,
            child: Text(
              pwb.displayQty,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: qtyColor,
                fontFamily: 'NotoSansArabic',
              ),
            ),
          ),
          // Status badge
          Expanded(
            flex: 2,
            child: Center(
              child: _StatusChip(
                stockStatus: status,
                expiryStatus: pwb.expiryStatus,
              ),
            ),
          ),
          // Sell price (supermarket only)
          if (!_isStockroom)
            Expanded(
              flex: 2,
              child: Text(
                '${MoneyUtils.formatInvoice(product.sellPrice)} ج.م',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'IBM Plex Mono',
                ),
              ),
            ),
          // Actions
          SizedBox(
            width: 132,
            child: isUntracked
                ? const SizedBox()
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _iconBtn(
                        icon: Icons.edit_outlined,
                        tooltip: 'تعديل الكمية',
                        color: VelocityColors.onSurfaceVariant,
                        onTap: () => _editQuantity(context),
                      ),
                      ...(_isStockroom
                          ? [
                              _iconBtn(
                                icon: isOut
                                    ? Icons.add_box_outlined
                                    : Icons.arrow_back,
                                tooltip: isOut ? 'استلام' : 'نقل للماركت',
                                color: VelocityColors.secondary,
                                onTap: isOut
                                    ? () => _openReceiving(context, ref)
                                    : () => _showTransfer(context, ref),
                              ),
                              _iconBtn(
                                icon: Icons.report_problem_outlined,
                                tooltip: 'تالف',
                                color: VelocityColors.error,
                                onTap: isOut
                                    ? null
                                    : () => _openDamage(context, ref),
                              ),
                            ]
                          : [
                              _iconBtn(
                                icon: Icons.arrow_forward,
                                tooltip: 'نقل للمخزن',
                                color: VelocityColors.onSurface,
                                onTap: isOut
                                    ? null
                                    : () => _openReverseTransfer(context, ref),
                              ),
                              _iconBtn(
                                icon: Icons.report_problem_outlined,
                                tooltip: 'تالف',
                                color: VelocityColors.error,
                                onTap: isOut
                                    ? null
                                    : () => _openDamage(context, ref),
                              ),
                            ]),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _editQuantity(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) =>
          _QtyEditDialog(product: pwb.product, focusLocation: location),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return IconButton(
      icon: Icon(icon, size: 18),
      tooltip: tooltip,
      color: color,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      onPressed: onTap,
    );
  }

  void _bump(BuildContext context, WidgetRef ref, String msg) {
    ref.read(inventoryRefreshProvider.notifier).state++;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: VelocityColors.secondary),
      );
    }
  }

  void _openReceiving(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          GoodsReceivingDialog(onSuccess: (m) => _bump(context, ref, m)),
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
        location: location,
        locationLabel: _isStockroom ? 'المخزن' : 'الماركت',
        onSuccess: (m) => _bump(context, ref, m),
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
        onSuccess: (m) => _bump(context, ref, m),
      ),
    );
  }

  void _openReverseTransfer(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ReverseTransferBottomSheet(
        supermarketPwb: pwb,
        onSuccess: (m) => _bump(context, ref, m),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final StockStatus stockStatus;
  final ExpiryStatus expiryStatus;
  const _StatusChip({required this.stockStatus, required this.expiryStatus});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = _badge();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
        'منتهي',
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

/// Quantity-only editor for a product's stockroom + supermarket balances.
/// Opened from the inventory table's edit icon; the field matching the panel
/// you clicked ([focusLocation]) is focused and its value pre-selected.
class _QtyEditDialog extends ConsumerStatefulWidget {
  final Product product;
  final String focusLocation;
  const _QtyEditDialog({required this.product, required this.focusLocation});

  @override
  ConsumerState<_QtyEditDialog> createState() => _QtyEditDialogState();
}

class _QtyEditDialogState extends ConsumerState<_QtyEditDialog> {
  final _srCtrl = TextEditingController();
  final _smCtrl = TextEditingController();
  final _srFocus = FocusNode();
  final _smFocus = FocusNode();
  bool _loading = true;
  bool _saving = false;

  bool get _isWeight => widget.product.type == 'weight';

  @override
  void initState() {
    super.initState();
    for (final f in [_srFocus, _smFocus]) {
      final ctrl = f == _srFocus ? _srCtrl : _smCtrl;
      f.addListener(() {
        if (f.hasFocus) {
          ctrl.selection = TextSelection(
            baseOffset: 0,
            extentOffset: ctrl.text.length,
          );
        }
      });
    }
    _load();
  }

  Future<void> _load() async {
    final dao = ref.read(stockDaoProvider);
    final sr = await dao.getBalance(
      widget.product.id,
      AppConstants.stockroomLocation,
    );
    final sm = await dao.getBalance(
      widget.product.id,
      AppConstants.supermarketLocation,
    );
    String fmt(int units, int grams) =>
        _isWeight ? (grams / 1000).toStringAsFixed(3) : units.toString();
    _srCtrl.text = fmt(sr?.quantityUnits ?? 0, sr?.quantityGrams ?? 0);
    _smCtrl.text = fmt(sm?.quantityUnits ?? 0, sm?.quantityGrams ?? 0);
    if (!mounted) return;
    setState(() => _loading = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      (widget.focusLocation == AppConstants.stockroomLocation
              ? _srFocus
              : _smFocus)
          .requestFocus();
    });
  }

  @override
  void dispose() {
    _srCtrl.dispose();
    _smCtrl.dispose();
    _srFocus.dispose();
    _smFocus.dispose();
    super.dispose();
  }

  int _parse(String raw) => _isWeight
      ? ((double.tryParse(raw.trim()) ?? 0) * 1000).round()
      : (int.tryParse(raw.trim()) ?? 0);

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref
        .read(productProvider.notifier)
        .setStockBalances(
          widget.product.id,
          isWeight: _isWeight,
          stockroom: _parse(_srCtrl.text),
          supermarket: _parse(_smCtrl.text),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم تحديث الكمية')));
  }

  @override
  Widget build(BuildContext context) {
    final unit = _isWeight ? 'كجم' : 'قطعة';
    return AlertDialog(
      title: Text(
        'تعديل كمية: ${widget.product.nameAr}',
        style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansArabic'),
      ),
      content: _loading
          ? const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator()),
            )
          : SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _srCtrl,
                    focusNode: _srFocus,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: _isWeight,
                    ),
                    decoration: InputDecoration(
                      labelText: 'الكمية في المخزن ($unit)',
                      prefixIcon: const Icon(Icons.warehouse_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _smCtrl,
                    focusNode: _smFocus,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: _isWeight,
                    ),
                    onSubmitted: (_) => _save(),
                    decoration: InputDecoration(
                      labelText: 'الكمية في الماركت ($unit)',
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving || _loading ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}
