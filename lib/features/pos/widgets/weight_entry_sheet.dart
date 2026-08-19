import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/utils/weight_utils.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';

/// Bottom sheet for entering a weight in kg via the on-screen numpad.
/// On confirm, calls `posProvider.notifier.addWeightItem(product, grams)`.
class WeightEntrySheet extends ConsumerStatefulWidget {
  final Product product;

  /// Available weight in supermarket (grams), already net of what's in the
  /// current cart. Used to validate that the entered weight doesn't exceed
  /// what can actually be sold.
  final int availableGrams;

  const WeightEntrySheet({
    super.key,
    required this.product,
    required this.availableGrams,
  });

  @override
  ConsumerState<WeightEntrySheet> createState() => _WeightEntrySheetState();
}

class _WeightEntrySheetState extends ConsumerState<WeightEntrySheet> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  /// Stockroom balance (grams) for this product — loaded async on open.
  int? _stockroomGrams;

  String get _input => _ctrl.text;

  @override
  void initState() {
    super.initState();
    // Focus the weight field as soon as the sheet opens so the cashier can
    // type immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    _loadStockroom();
  }

  Future<void> _loadStockroom() async {
    final bal = await ref
        .read(stockDaoProvider)
        .getBalance(widget.product.id, AppConstants.stockroomLocation);
    if (!mounted) return;
    setState(() => _stockroomGrams = bal?.quantityGrams ?? 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The entered weight is now in GRAMS (integer).
  int get _weightGrams => int.tryParse(_input) ?? 0;

  int get _lineTotalPiastres =>
      weightLineTotal(_weightGrams, widget.product.sellPrice);

  String? get _error {
    if (_weightGrams == 0) return null;
    if (widget.product.tracksInventory &&
        _weightGrams > widget.availableGrams) {
      return 'الوزن المطلوب يتجاوز المتاح '
          '(${widget.availableGrams} جرام)';
    }
    return null;
  }

  bool get _canConfirm => _weightGrams > 0 && _error == null;

  /// Set the field text and refresh.
  void _setText(String v) {
    _ctrl.value = TextEditingValue(
      text: v,
      selection: TextSelection.collapsed(offset: v.length),
    );
    setState(() {});
  }

  /// Quick preset buttons ACCUMULATE (in grams) on top of the current value.
  /// e.g. كيلو + كيلو = 2000, كيلو + نص = 1500.
  void _addPreset(int grams) {
    final next = (int.tryParse(_input) ?? 0) + grams;
    _setText('$next');
  }

  void _confirm() {
    if (!_canConfirm) return;
    ref.read(posProvider.notifier).addWeightItem(widget.product, _weightGrams);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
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
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                'إضافة منتج وزني للفاتورة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF4FB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.scale_outlined,
                      size: 26,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.nameAr,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'كود: ${p.sku}',
                          style: TextStyle(
                            fontSize: 12,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'سعر الكيلو: ${MoneyUtils.formatInvoice(p.sellPrice)} ج.م',
                          style: const TextStyle(fontSize: 13),
                        ),
                        if (p.tracksInventory) ...[
                          Text(
                            'المتاح في الماركت: ${widget.availableGrams} جرام',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: VelocityColors.secondary,
                            ),
                          ),
                          Text(
                            _stockroomGrams == null
                                ? 'المتاح في المخزن: ...'
                                : 'المتاح في المخزن: ${_stockroomGrams!} جرام',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'الوزن (جرام):',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  // Editable field — supports typing with the keyboard.
                  TextField(
                    controller: _ctrl,
                    focusNode: _focus,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'NotoSansArabic',
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _confirm(),
                    decoration: InputDecoration(
                      hintText: '0',
                      filled: true,
                      fillColor: VelocityColors.surfaceContainerLowest,
                      suffixText: 'جرام',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _error != null
                              ? VelocityColors.error
                              : VelocityColors.outlineVariant,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _error != null
                              ? VelocityColors.error
                              : VelocityColors.outlineVariant,
                        ),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  // Quick preset chips — accumulate on tap.
                  Row(
                    children: [
                      Expanded(
                        child: _PresetBtn(
                          label: 'ربع',
                          grams: '250',
                          onTap: () => _addPreset(250),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PresetBtn(
                          label: 'نص',
                          grams: '500',
                          onTap: () => _addPreset(500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PresetBtn(
                          label: 'كيلو إلا ربع',
                          grams: '750',
                          onTap: () => _addPreset(750),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PresetBtn(
                          label: 'كيلو',
                          grams: '1000',
                          onTap: () => _addPreset(1000),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            // Live calc
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الحساب:',
                    style: TextStyle(
                      fontSize: 12,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$_weightGrams جرام × '
                    '${MoneyUtils.formatInvoice(p.sellPrice)}/كيلو = '
                    '${MoneyUtils.formatInvoice(_lineTotalPiastres)} ج.م',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _error!,
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        // Quick reset to clear an over-typed value.
                        if (_input.isNotEmpty) {
                          _setText('');
                        } else {
                          Navigator.of(context).pop(false);
                        }
                      },
                      child: Text(_input.isEmpty ? 'إلغاء' : 'مسح'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _canConfirm ? _confirm : null,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('إضافة للفاتورة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VelocityColors.secondary,
                        foregroundColor: VelocityColors.onSecondary,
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

/// A quick-weight preset button (e.g. ربع / نص / كيلو). Adds its weight to
/// the running total each time it's tapped.
class _PresetBtn extends StatelessWidget {
  final String label;
  final String grams;
  final VoidCallback onTap;
  const _PresetBtn({
    required this.label,
    required this.grams,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VelocityColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        splashColor: VelocityColors.primary.withValues(alpha: 0.14),
        highlightColor: VelocityColors.primary.withValues(alpha: 0.08),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: VelocityColors.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$grams جرام',
                style: TextStyle(
                  fontSize: 10,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
