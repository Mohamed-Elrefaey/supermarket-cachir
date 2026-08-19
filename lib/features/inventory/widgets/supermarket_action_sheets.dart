import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/app_theme.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Reverse transfer (supermarket → stockroom)
// ─────────────────────────────────────────────────────────────────────────────

class ReverseTransferBottomSheet extends ConsumerStatefulWidget {
  final ProductWithBalance supermarketPwb;
  final void Function(String message) onSuccess;

  const ReverseTransferBottomSheet({
    super.key,
    required this.supermarketPwb,
    required this.onSuccess,
  });

  @override
  ConsumerState<ReverseTransferBottomSheet> createState() =>
      _ReverseTransferBottomSheetState();
}

class _ReverseTransferBottomSheetState
    extends ConsumerState<ReverseTransferBottomSheet> {
  StockBalance? _stockroomBalance;
  bool _loading = true;
  late final TextEditingController _qtyCtrl;
  String? _err;
  bool _submitting = false;

  ProductWithBalance get _pwb => widget.supermarketPwb;
  bool get _isWeight => _pwb.isWeight;

  int get _smUnits => _pwb.quantityUnits;
  int get _smGrams => _pwb.quantityGrams;
  int get _srUnits => _stockroomBalance?.quantityUnits ?? 0;
  int get _srGrams => _stockroomBalance?.quantityGrams ?? 0;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: _isWeight ? '0.000' : '1');
    _qtyCtrl.addListener(_validate);
    _loadStockroomBalance();
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStockroomBalance() async {
    final dao = ref.read(stockDaoProvider);
    final b = await dao.getBalance(
      _pwb.product.id,
      AppConstants.stockroomLocation,
    );
    if (!mounted) return;
    setState(() {
      _stockroomBalance = b;
      _loading = false;
    });
  }

  int get _units => _isWeight ? 0 : (int.tryParse(_qtyCtrl.text.trim()) ?? 0);
  int get _grams {
    if (!_isWeight) return 0;
    final kg = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
    return (kg * 1000).round();
  }

  void _validate() {
    String? err;
    if (_isWeight) {
      if (_grams <= 0)
        err = 'أدخل وزناً أكبر من صفر';
      else if (_grams > _smGrams)
        err = 'الكمية تتجاوز المتاح في الماركت';
    } else {
      if (_units <= 0)
        err = 'أدخل كمية أكبر من صفر';
      else if (_units > _smUnits)
        err = 'الكمية تتجاوز المتاح في الماركت';
    }
    if (mounted) setState(() => _err = err);
  }

  bool get _canConfirm =>
      _err == null && !_submitting && (_isWeight ? _grams > 0 : _units > 0);

  void _setMax() {
    if (_isWeight) {
      _qtyCtrl.text = (_smGrams / 1000).toStringAsFixed(3);
    } else {
      _qtyCtrl.text = '$_smUnits';
    }
  }

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    setState(() => _submitting = true);
    final userId = ref.read(authProvider).user?.id ?? 1;
    final service = ref.read(inventoryServiceProvider);

    final (_, failure) = await service.transferStockBack(
      _pwb.product.id,
      userId,
      units: _units,
      grams: _grams,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (failure != null) {
      setState(() => _err = 'فشل النقل: الكمية غير متاحة');
      return;
    }
    final qty = _isWeight
        ? '${(_grams / 1000).toStringAsFixed(3)} كجم'
        : '$_units قطعة';
    widget.onSuccess('✓ تم نقل $qty من ${_pwb.product.nameAr} إلى المخزن');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'نقل منتج إلى المخزن',
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ProductHeader(product: _pwb.product),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BalanceCell(
                          label: 'المتاح في الماركت',
                          value: _pwb.displayQty,
                          color: const Color(0xFF1D4ED8),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: VelocityColors.outlineVariant,
                      ),
                      Expanded(
                        child: _BalanceCell(
                          label: 'الموجود بالمخزن',
                          value: _stockroomBalance == null
                              ? 'غير موجود'
                              : _isWeight
                              ? '${(_srGrams / 1000).toStringAsFixed(3)} كجم'
                              : '$_srUnits قطعة',
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'الكمية المراد نقلها:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QtyInput(
                        controller: _qtyCtrl,
                        isWeight: _isWeight,
                        onMax: _setMax,
                      ),
                      if (_err != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _err!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.expiryRed,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _ActionRow(
                  primaryLabel: _submitting ? 'جاري النقل...' : 'تأكيد النقل',
                  primaryColor: const Color(0xFF1D4ED8),
                  submitting: _submitting,
                  onCancel: () => Navigator.of(context).pop(),
                  onConfirm: _canConfirm ? _confirm : null,
                ),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Damage / waste (تالف) — supermarket location
// ─────────────────────────────────────────────────────────────────────────────

const _damageReasons = <String, String>{
  'broken': 'مكسور أو تالف',
  'expired': 'منتهي الصلاحية',
  'manufacturingDefect': 'عيب تصنيع',
  'other': 'أخرى',
};

class DamageBottomSheet extends ConsumerStatefulWidget {
  final ProductWithBalance supermarketPwb;
  final void Function(String message) onSuccess;

  /// Which location's stock is being marked as damaged, and its Arabic label.
  /// Defaults to the supermarket so existing call sites are unchanged.
  final String location;
  final String locationLabel;

  const DamageBottomSheet({
    super.key,
    required this.supermarketPwb,
    required this.onSuccess,
    this.location = AppConstants.supermarketLocation,
    this.locationLabel = 'الماركت',
  });

  @override
  ConsumerState<DamageBottomSheet> createState() => _DamageBottomSheetState();
}

class _DamageBottomSheetState extends ConsumerState<DamageBottomSheet> {
  late final TextEditingController _qtyCtrl;
  String _reasonKey = 'broken';
  String? _err;
  bool _submitting = false;

  ProductWithBalance get _pwb => widget.supermarketPwb;
  bool get _isWeight => _pwb.isWeight;
  int get _smUnits => _pwb.quantityUnits;
  int get _smGrams => _pwb.quantityGrams;

  int get _units => _isWeight ? 0 : (int.tryParse(_qtyCtrl.text.trim()) ?? 0);
  int get _grams {
    if (!_isWeight) return 0;
    final kg = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
    return (kg * 1000).round();
  }

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: _isWeight ? '0.000' : '1');
    _qtyCtrl.addListener(_validate);
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _validate() {
    String? err;
    if (_isWeight) {
      if (_grams <= 0)
        err = 'أدخل وزناً أكبر من صفر';
      else if (_grams > _smGrams) {
        err = 'الكمية تتجاوز المتاح في ${widget.locationLabel}';
      }
    } else {
      if (_units <= 0)
        err = 'أدخل كمية أكبر من صفر';
      else if (_units > _smUnits) {
        err = 'الكمية تتجاوز المتاح في ${widget.locationLabel}';
      }
    }
    if (mounted) setState(() => _err = err);
  }

  bool get _canConfirm =>
      _err == null && !_submitting && (_isWeight ? _grams > 0 : _units > 0);

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    setState(() => _submitting = true);
    final userId = ref.read(authProvider).user?.id ?? 1;
    final service = ref.read(inventoryServiceProvider);

    final (_, failure) = await service.damageProduct(
      _pwb.product.id,
      userId,
      widget.location,
      units: _units,
      grams: _grams,
      reason: _reasonKey,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (failure != null) {
      setState(() => _err = 'فشل التسجيل: الكمية غير متاحة');
      return;
    }
    final qty = _isWeight
        ? '${(_grams / 1000).toStringAsFixed(3)} كجم'
        : '$_units قطعة';
    widget.onSuccess('✓ تم تسجيل $qty من ${_pwb.product.nameAr} كتالف');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'تسجيل تالف',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ProductHeader(product: _pwb.product),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: _BalanceCell(
              label: 'المتاح في ${widget.locationLabel}',
              value: _pwb.displayQty,
              color: const Color(0xFF1D4ED8),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الكمية التالفة:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                _QtyInput(
                  controller: _qtyCtrl,
                  isWeight: _isWeight,
                  onMax: () {
                    _qtyCtrl.text = _isWeight
                        ? (_smGrams / 1000).toStringAsFixed(3)
                        : '$_smUnits';
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'السبب:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: _reasonKey,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    isDense: true,
                  ),
                  items: _damageReasons.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _reasonKey = v);
                  },
                ),
                if (_err != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _err!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.expiryRed,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          _ActionRow(
            primaryLabel: _submitting ? 'جاري التسجيل...' : 'تأكيد التسجيل',
            primaryColor: AppTheme.expiryRed,
            submitting: _submitting,
            onCancel: () => Navigator.of(context).pop(),
            onConfirm: _canConfirm ? _confirm : null,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared sub-widgets (private)
// ─────────────────────────────────────────────────────────────────────────────

class _SheetShell extends StatelessWidget {
  final String title;
  final Widget child;
  const _SheetShell({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(height: 1),
            child,
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  final Product product;
  const _ProductHeader({required this.product});

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                  product.nameAr,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'كود: ${product.sku}',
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
    );
  }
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

class _QtyInput extends StatelessWidget {
  final TextEditingController controller;
  final bool isWeight;
  final VoidCallback onMax;
  const _QtyInput({
    required this.controller,
    required this.isWeight,
    required this.onMax,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: isWeight
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.number,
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
              suffixText: isWeight ? 'كجم' : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: onMax,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            minimumSize: const Size(0, 0),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('MAX', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  final String primaryLabel;
  final Color primaryColor;
  final bool submitting;
  final VoidCallback onCancel;
  final VoidCallback? onConfirm;
  const _ActionRow({
    required this.primaryLabel,
    required this.primaryColor,
    required this.submitting,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: submitting ? null : onCancel,
              child: const Text('إلغاء'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: onConfirm,
              icon: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check, size: 18),
              label: Text(primaryLabel),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
