import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/app_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/carton_piece_input.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';

class TransferBottomSheet extends ConsumerStatefulWidget {
  final ProductWithBalance stockroomPwb;
  final void Function(String message) onSuccess;

  const TransferBottomSheet({
    super.key,
    required this.stockroomPwb,
    required this.onSuccess,
  });

  @override
  ConsumerState<TransferBottomSheet> createState() =>
      _TransferBottomSheetState();
}

class _TransferBottomSheetState extends ConsumerState<TransferBottomSheet> {
  StockBalance? _supermarketBalance;
  bool _loadingBalance = true;

  late final TextEditingController _qtyCtrl;
  String? _validationError;
  bool _isSubmitting = false;

  // Carton mode: when the product has a carton concept, use the
  // CartonPieceInput and track the resolved total pieces here.
  int _cartonTotalPieces = 0;

  ProductWithBalance get _pwb => widget.stockroomPwb;
  bool get _isWeight => _pwb.isWeight;
  bool get _isCarton =>
      !_isWeight && hasCartonConcept(_pwb.product.piecesPerCarton);

  int get _stockroomUnits => _pwb.quantityUnits;
  int get _stockroomGrams => _pwb.quantityGrams;
  int get _supermarketUnits => _supermarketBalance?.quantityUnits ?? 0;
  int get _supermarketGrams => _supermarketBalance?.quantityGrams ?? 0;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: _isWeight ? '0.000' : '1');
    _qtyCtrl.addListener(_validate);
    _loadSupermarketBalance();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSupermarketBalance() async {
    final dao = ref.read(stockDaoProvider);
    final b = await dao.getBalance(
      _pwb.product.id,
      AppConstants.supermarketLocation,
    );
    if (!mounted) return;
    setState(() {
      _supermarketBalance = b;
      _loadingBalance = false;
    });
  }

  // ── Quantity parsing ────────────────────────────────────────────────────────

  int get _parsedUnits {
    if (_isWeight) return 0;
    if (_isCarton) return _cartonTotalPieces;
    return int.tryParse(_qtyCtrl.text.trim()) ?? 0;
  }

  int get _parsedGrams {
    if (!_isWeight) return 0;
    final kg = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
    return (kg * 1000).round();
  }

  String get _displayQtyAfterTransfer {
    if (_isWeight) {
      final g = _parsedGrams;
      final newSm = _supermarketGrams + g;
      final newSr = (_stockroomGrams - g).clamp(0, _stockroomGrams);
      final smKg = (newSm / 1000).toStringAsFixed(3);
      final srKg = (newSr / 1000).toStringAsFixed(3);
      return 'المخزن: $srKg كجم → السوبر ماركت: $smKg كجم';
    } else {
      final u = _parsedUnits;
      final newSm = _supermarketUnits + u;
      final newSr = (_stockroomUnits - u).clamp(0, _stockroomUnits);
      if (_isCarton) {
        final ppc = _pwb.product.piecesPerCarton!;
        final srBreak = CartonBreakdown(
          totalPieces: newSr,
          piecesPerCarton: ppc,
        );
        return 'المخزن: ${srBreak.formatted} ($newSr قطعة) '
            '→ السوبر ماركت: $newSm قطعة';
      }
      return 'المخزن: $newSr قطعة → السوبر ماركت: $newSm قطعة';
    }
  }

  void _validate() {
    String? err;
    if (_isWeight) {
      final g = _parsedGrams;
      if (g <= 0)
        err = 'أدخل كمية أكبر من صفر';
      else if (g > _stockroomGrams)
        err = 'الكمية المطلوبة تتجاوز المتاح في المخزن';
    } else {
      final u = _parsedUnits;
      if (u <= 0)
        err = 'أدخل كمية أكبر من صفر';
      else if (u > _stockroomUnits)
        err = 'الكمية المطلوبة تتجاوز المتاح في المخزن';
    }
    if (mounted) setState(() => _validationError = err);
  }

  bool get _canConfirm {
    if (_validationError != null) return false;
    if (_isWeight) return _parsedGrams > 0;
    return _parsedUnits > 0;
  }

  // ── Stepper helpers (piece products) ────────────────────────────────────────

  void _increment() {
    final current = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    _qtyCtrl.text = (current + 1).toString();
  }

  void _decrement() {
    final current = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (current > 0) _qtyCtrl.text = (current - 1).toString();
  }

  void _setMax() {
    if (_isWeight) {
      final maxKg = _stockroomGrams / 1000;
      _qtyCtrl.text = maxKg.toStringAsFixed(3);
    } else {
      _qtyCtrl.text = _stockroomUnits.toString();
    }
  }

  // ── Confirm ─────────────────────────────────────────────────────────────────

  Future<void> _confirmTransfer() async {
    _validate();
    if (!_canConfirm) return;
    setState(() => _isSubmitting = true);

    final userId = ref.read(authProvider).user?.id ?? 1;
    final service = ref.read(inventoryServiceProvider);

    final (_, failure) = await service.transferStock(
      _pwb.product.id,
      userId,
      units: _isWeight ? 0 : _parsedUnits,
      grams: _isWeight ? _parsedGrams : 0,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (failure != null) {
      setState(() {
        _validationError = 'فشل النقل: الكمية غير متاحة في المخزن';
      });
      return;
    }

    final qty = _isWeight
        ? '${(_parsedGrams / 1000).toStringAsFixed(3)} كجم'
        : '$_parsedUnits قطعة';
    widget.onSuccess(
      '✓ تم نقل $qty من ${_pwb.product.nameAr} إلى السوبر ماركت',
    );
    if (mounted) Navigator.of(context).pop();
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle + title
            _Handle(),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Text(
                'نقل منتج إلى السوبر ماركت',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(height: 1),

            // Product info
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: VelocityColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 28,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pwb.product.nameAr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: VelocityColors.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'كود: ${_pwb.product.sku}',
                          style: TextStyle(
                            fontSize: 12,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Availability summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: _loadingBalance
                  ? const Center(child: CircularProgressIndicator())
                  : Row(
                      children: [
                        Expanded(
                          child: _BalanceCell(
                            label: 'المتاح في المخزن',
                            value: _isCarton
                                ? '${CartonBreakdown(totalPieces: _stockroomUnits, piecesPerCarton: _pwb.product.piecesPerCarton!).formatted}\n($_stockroomUnits قطعة)'
                                : _pwb.displayQty,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 36,
                          color: VelocityColors.outlineVariant,
                        ),
                        Expanded(
                          child: _BalanceCell(
                            label: 'الموجود بالسوبر ماركت',
                            value: _supermarketBalance == null
                                ? 'غير موجود'
                                : _isWeight
                                ? '${(_supermarketGrams / 1000).toStringAsFixed(3)} كجم'
                                : '$_supermarketUnits قطعة',
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                      ],
                    ),
            ),
            const Divider(height: 1),

            // Quantity input
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الكمية المراد نقلها:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: VelocityColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_isWeight)
                    _WeightInput(controller: _qtyCtrl, onMax: _setMax)
                  else if (_isCarton)
                    CartonPieceInput(
                      piecesPerCarton: _pwb.product.piecesPerCarton!,
                      maxTotalPieces: _stockroomUnits,
                      onTotalPiecesChanged: (total) {
                        setState(() => _cartonTotalPieces = total);
                        _validate();
                      },
                    )
                  else
                    _PieceStepper(
                      controller: _qtyCtrl,
                      onDecrement: _decrement,
                      onIncrement: _increment,
                      onMax: _setMax,
                    ),
                  if (_validationError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _validationError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.expiryRed,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),

            // Preview
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'بعد النقل:',
                    style: TextStyle(
                      fontSize: 13,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _displayQtyAfterTransfer,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: VelocityColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Action buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: (!_canConfirm || _isSubmitting)
                          ? null
                          : _confirmTransfer,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: Text(
                        _isSubmitting ? 'جاري النقل...' : 'تأكيد النقل',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────────────────

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.only(top: 12, bottom: 6),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

class _BalanceCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _BalanceCell({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: TextStyle(fontSize: 11, color: VelocityColors.onSurfaceVariant),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    ],
  );
}

class _PieceStepper extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onMax;

  const _PieceStepper({
    required this.controller,
    required this.onDecrement,
    required this.onIncrement,
    required this.onMax,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepBtn(icon: Icons.remove, onTap: onDecrement),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _StepBtn(icon: Icons.add, onTap: onIncrement),
        const SizedBox(width: 8),
        _MaxBtn(onTap: onMax),
      ],
    );
  }
}

class _WeightInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onMax;

  const _WeightInput({required this.controller, required this.onMax});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              suffixText: 'كجم',
            ),
          ),
        ),
        const SizedBox(width: 8),
        _MaxBtn(onTap: onMax),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: VelocityColors.surfaceContainerLow,
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(icon, size: 20, color: VelocityColors.onSurface),
      ),
    ),
  );
}

class _MaxBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _MaxBtn({required this.onTap});

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: const Size(0, 0),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: const Text('MAX', style: TextStyle(fontSize: 12)),
  );
}
