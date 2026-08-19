import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/app_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';

/// Why is this dialog being shown? Controls only the header copy.
enum SmartScanReason {
  /// Product has 0 in supermarket.
  notInSupermarket,

  /// Product has stock but the current cart already consumed all of it.
  exhaustedByCart,
}

/// Smart transfer dialog used when a scanned product cannot be added to the
/// cart because the supermarket has nothing left to sell. Lets the cashier
/// choose how many to bring from the stockroom and whether to auto-add one
/// unit to the current invoice after the transfer succeeds.
class SmartScanTransferDialog extends ConsumerStatefulWidget {
  final Product product;
  final int supermarketUnits;
  final int supermarketGrams;
  final int cartUnits;
  final int cartGrams;
  final int stockroomUnits;
  final int stockroomGrams;
  final SmartScanReason reason;

  const SmartScanTransferDialog({
    super.key,
    required this.product,
    required this.supermarketUnits,
    required this.supermarketGrams,
    required this.cartUnits,
    required this.cartGrams,
    required this.stockroomUnits,
    required this.stockroomGrams,
    required this.reason,
  });

  @override
  ConsumerState<SmartScanTransferDialog> createState() =>
      _SmartScanTransferDialogState();
}

class _SmartScanTransferDialogState
    extends ConsumerState<SmartScanTransferDialog> {
  late final TextEditingController _qtyCtrl;
  bool _addToInvoice = true;
  String? _error;
  bool _submitting = false;

  bool get _isWeight => widget.product.type == 'weight';

  @override
  void initState() {
    super.initState();
    // Default: 1 piece, or 0.100 kg for weight.
    _qtyCtrl = TextEditingController(text: _isWeight ? '0.100' : '1');
    _qtyCtrl.addListener(_validate);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  // ── Parsed quantities ─────────────────────────────────────────────────────

  int get _units {
    if (_isWeight) return 0;
    return int.tryParse(_qtyCtrl.text.trim()) ?? 0;
  }

  int get _grams {
    if (!_isWeight) return 0;
    final kg = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
    return (kg * 1000).round();
  }

  int get _maxUnits => widget.stockroomUnits;
  int get _maxGrams => widget.stockroomGrams;
  int get _minUnits => 1;
  int get _minGrams => 1; // 0.001 kg

  // ── Stepper actions (piece) ────────────────────────────────────────────────

  void _inc() {
    if (_isWeight) {
      final cur = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
      final next = (cur + 0.1).clamp(0.001, _maxGrams / 1000);
      _qtyCtrl.text = next.toStringAsFixed(3);
    } else {
      final next = (_units + 1).clamp(_minUnits, _maxUnits);
      _qtyCtrl.text = next.toString();
    }
  }

  void _dec() {
    if (_isWeight) {
      final cur = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
      final next = (cur - 0.1).clamp(0.001, _maxGrams / 1000);
      _qtyCtrl.text = next.toStringAsFixed(3);
    } else {
      final next = (_units - 1).clamp(_minUnits, _maxUnits);
      _qtyCtrl.text = next.toString();
    }
  }

  // ── Validation ─────────────────────────────────────────────────────────────

  void _validate() {
    String? err;
    if (_isWeight) {
      final g = _grams;
      if (g <= 0) {
        err = 'أدخل وزناً أكبر من صفر';
      } else if (g > _maxGrams) {
        err = 'الكمية تتجاوز المتاح في المخزن';
      }
    } else {
      final u = _units;
      if (u <= 0) {
        err = 'أدخل كمية أكبر من صفر';
      } else if (u > _maxUnits) {
        err = 'الكمية تتجاوز المتاح في المخزن';
      }
    }
    if (mounted) setState(() => _error = err);
  }

  bool get _canConfirm {
    if (_submitting || _error != null) return false;
    return _isWeight ? _grams > 0 : _units > 0;
  }

  // ── Live preview helpers ──────────────────────────────────────────────────

  String _previewLine() {
    if (_isWeight) {
      final transferKg = _grams / 1000;
      final newSr = (widget.stockroomGrams - _grams).clamp(
        0,
        widget.stockroomGrams,
      );
      final newSm = widget.supermarketGrams + _grams;
      return 'المخزن: ${(newSr / 1000).toStringAsFixed(3)} كجم ← '
          'الماركت: ${(newSm / 1000).toStringAsFixed(3)} كجم '
          '(منقول: ${transferKg.toStringAsFixed(3)} كجم)';
    }
    final newSr = (widget.stockroomUnits - _units).clamp(
      0,
      widget.stockroomUnits,
    );
    final newSm = widget.supermarketUnits + _units;
    return 'المخزن: $newSr قطعة ← الماركت: $newSm قطعة';
  }

  // ── Confirm ───────────────────────────────────────────────────────────────

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    setState(() => _submitting = true);

    final userId = ref.read(authProvider).user?.id ?? 1;
    final service = ref.read(inventoryServiceProvider);

    final (_, failure) = await service.transferStock(
      widget.product.id,
      userId,
      units: _units,
      grams: _grams,
    );
    if (!mounted) return;

    if (failure != null) {
      setState(() {
        _submitting = false;
        _error = 'فشل النقل. تحقق من المخزن.';
      });
      return;
    }

    // Per spec: invoice quantity is independent from transfer quantity.
    // Checkbox ON → add 1 unit to current cart (regardless of how many were
    // transferred). Weight products: PosNotifier.addItem defaults to qtyUnits=1,
    // cashier will adjust grams on the cart row (existing limitation).
    if (_addToInvoice) {
      ref.read(posProvider.notifier).addItem(widget.product);
    }

    ref.read(inventoryRefreshProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop(true);
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const SizedBox(height: 10),
                Divider(height: 1, color: VelocityColors.outlineVariant),
                const SizedBox(height: 12),
                _productRow(),
                const SizedBox(height: 12),
                Divider(height: 1, color: VelocityColors.outlineVariant),
                const SizedBox(height: 10),
                _balanceBlock(),
                const SizedBox(height: 10),
                Divider(height: 1, color: VelocityColors.outlineVariant),
                const SizedBox(height: 12),
                const Text(
                  'الكمية المراد نقلها إلى الماركت:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _qtyInput(),
                if (_error != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.expiryRed,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _addToInvoiceCheckbox(),
                const SizedBox(height: 10),
                Divider(height: 1, color: VelocityColors.outlineVariant),
                const SizedBox(height: 8),
                _previewBlock(),
                const SizedBox(height: 14),
                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Sub-builders ──────────────────────────────────────────────────────────

  Widget _header() {
    final title = widget.reason == SmartScanReason.exhaustedByCart
        ? 'نفدت الكمية المتاحة في الماركت'
        : 'المنتج غير متوفر في الماركت';
    return Row(
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          color: Color(0xFFD97706),
          size: 26,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: VelocityColors.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _productRow() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FB),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.inventory_2_outlined,
            size: 24,
            color: VelocityColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.product.nameAr,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'كود: ${widget.product.sku}',
                style: TextStyle(
                  fontSize: 11,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _balanceBlock() {
    final sm = _isWeight
        ? '${(widget.supermarketGrams / 1000).toStringAsFixed(3)} كجم'
        : '${widget.supermarketUnits} قطعة';
    final cart = _isWeight
        ? '${(widget.cartGrams / 1000).toStringAsFixed(3)} كجم'
        : '${widget.cartUnits} قطعة';
    final availSm = _isWeight
        ? '${((widget.supermarketGrams - widget.cartGrams).clamp(0, widget.supermarketGrams) / 1000).toStringAsFixed(3)} كجم'
        : '${(widget.supermarketUnits - widget.cartUnits).clamp(0, widget.supermarketUnits)} قطعة';
    final srIsCarton =
        !_isWeight && hasCartonConcept(widget.product.piecesPerCarton);
    final String sr;
    if (_isWeight) {
      sr = '${(widget.stockroomGrams / 1000).toStringAsFixed(3)} كجم';
    } else if (srIsCarton) {
      final breakdown = CartonBreakdown(
        totalPieces: widget.stockroomUnits,
        piecesPerCarton: widget.product.piecesPerCarton!,
      );
      sr = '${breakdown.formatted} (${widget.stockroomUnits} قطعة)';
    } else {
      sr = '${widget.stockroomUnits} قطعة';
    }

    return Column(
      children: [
        _statLine(Icons.storefront_outlined, 'رصيد الماركت:', sm),
        _statLine(Icons.shopping_cart_outlined, 'في الفاتورة الحالية:', cart),
        _statLine(
          Icons.bar_chart,
          'المتاح للبيع:',
          availSm,
          valueColor: AppTheme.expiryRed,
        ),
        Divider(height: 14, color: VelocityColors.outlineVariant),
        _statLine(
          Icons.inventory_2_outlined,
          'المتاح في المخزن:',
          sr,
          valueColor: AppTheme.primaryGreen,
        ),
      ],
    );
  }

  Widget _statLine(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: VelocityColors.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? VelocityColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _qtyInput() {
    if (_isWeight) {
      return TextField(
        controller: _qtyCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          suffixText: 'كجم',
          helperText:
              'الحد الأقصى: ${(_maxGrams / 1000).toStringAsFixed(3)} كجم',
        ),
      );
    }
    return Row(
      children: [
        _stepBtn(Icons.remove, _dec),
        Expanded(
          child: TextField(
            controller: _qtyCtrl,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              helperText: 'الحد الأقصى: $_maxUnits قطعة',
            ),
          ),
        ),
        _stepBtn(Icons.add, _inc),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 22, color: VelocityColors.onSurface),
        ),
      ),
    );
  }

  Widget _addToInvoiceCheckbox() {
    return InkWell(
      onTap: () => setState(() => _addToInvoice = !_addToInvoice),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: _addToInvoice,
              onChanged: (v) => setState(() => _addToInvoice = v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 4),
            const Expanded(
              child: Text(
                'إضافة قطعة واحدة للفاتورة بعد النقل',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewBlock() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'بعد النقل:',
            style: TextStyle(
              fontSize: 11,
              color: VelocityColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _previewLine(),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _actions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: _canConfirm ? _confirm : null,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check, size: 18),
            label: Text(_submitting ? 'جاري النقل...' : 'نقل وإضافة للفاتورة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 46),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper dialogs (compact alerts)
// ─────────────────────────────────────────────────────────────────────────────

/// "نفد تماماً" — supermarket has 0 available (after deducting cart) and
/// stockroom also 0. Shows the rich breakdown the cashier needs to understand
/// why the scan failed.
Future<void> showFullyExhaustedDialog(
  BuildContext context, {
  required String productName,
  required int supermarketBalance,
  required int cartQty,
  required int stockroomBalance,
  required bool isWeight,
}) {
  String fmt(int v) =>
      isWeight ? '${(v / 1000).toStringAsFixed(3)} كجم' : '$v قطعة';

  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.block, color: AppTheme.expiryRed, size: 26),
          SizedBox(width: 8),
          Expanded(child: Text('المنتج نفد تماماً')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            productName,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _row(
            Icons.storefront_outlined,
            'رصيد الماركت:',
            fmt(supermarketBalance),
          ),
          _row(
            Icons.shopping_cart_outlined,
            'في الفاتورة الحالية:',
            fmt(cartQty),
          ),
          _row(
            Icons.inventory_2_outlined,
            'رصيد المخزن:',
            fmt(stockroomBalance),
          ),
          const SizedBox(height: 12),
          const Text(
            'لا يمكن إضافة المزيد من هذا المنتج. يرجى طلب توريد جديد من المورد.',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('حسناً'),
        ),
      ],
    ),
  );
}

Widget _row(IconData icon, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Icon(icon, size: 14, color: VelocityColors.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: VelocityColors.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// Legacy compact alert (kept for callers that still use it).
Future<void> showAllOutOfStockDialog(BuildContext context, String name) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('نفد المخزون'),
      content: Text(
        'المنتج "$name" نفد من المخزن والماركت. '
        'يرجى طلب توريد جديد.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('حسناً'),
        ),
      ],
    ),
  );
}

/// Shown when a scanned product has zero stock in BOTH the supermarket and the
/// stockroom (and stock warnings are enabled). Warns the cashier and asks
/// whether to add it to the invoice anyway. Returns true if "نعم" was picked.
Future<bool?> showOutOfStockAddDialog(
  BuildContext context, {
  required String productName,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      title: Row(
        children: const [
          Icon(
            Icons.warning_amber_rounded,
            color: AppTheme.expiryRed,
            size: 26,
          ),
          SizedBox(width: 8),
          Expanded(child: Text('المنتج غير متوفر')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            productName,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const Text(
            'لا توجد كمية من هذا المنتج في الماركت ولا في المخزن.\n'
            'هل تريد إضافته إلى الفاتورة؟',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('لا'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('نعم، أضف'),
        ),
      ],
    ),
  );
}

/// Shown when a scanned barcode doesn't match any product in the DB. Asks
/// whether to register the product now. Returns true if "نعم" was picked.
Future<bool?> showUnregisteredProductDialog(
  BuildContext context,
  String barcode,
) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.error_outline, color: AppTheme.expiryRed, size: 26),
          SizedBox(width: 8),
          Expanded(child: Text('منتج غير مسجل')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'هذا المنتج غير مسجل في النظام.\nهل تريد إضافته الآن؟',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'الباركود: $barcode',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VelocityColors.onSurface,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('لا'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('نعم، أضف المنتج'),
        ),
      ],
    ),
  );
}

/// Compact dialog for the expired branch.
Future<void> showExpiredProductDialog(BuildContext context, String name) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('منتهي الصلاحية'),
      content: Text('المنتج "$name" منتهي الصلاحية — لا يمكن بيعه.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('حسناً'),
        ),
      ],
    ),
  );
}
