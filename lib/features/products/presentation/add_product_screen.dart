import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/printing/label_printer.dart';
import 'package:pos_supermarket/core/printing/label_widget.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/features/products/presentation/category_picker_sheet.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

import 'product_notifier.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  /// When provided (e.g. opened from the POS after scanning an unregistered
  /// barcode), the barcode field is pre-filled and locked to a GTIN product,
  /// so the new product is guaranteed to carry the scanned barcode.
  final String? initialBarcode;

  const AddProductScreen({super.key, this.initialBarcode});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  String _type = 'piece_gtin';
  final _nameArCtrl = TextEditingController();
  final _nameEnCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _sellCtrl = TextEditingController();
  final _initialQtyCtrl = TextEditingController();
  final _initialWeightCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController(text: '10');
  final _labelsCountCtrl = TextEditingController();
  final _piecesPerCartonCtrl = TextEditingController();
  final _cartonsCountCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _scaleCodeCtrl = TextEditingController();
  final _nameArFocus = FocusNode();
  DateTime? _expiryDate;
  bool _tracksInventory = true;
  bool _hasCarton = false;
  bool _isSaving = false;

  /// True when launched from a POS scan — the barcode is fixed and the type
  /// selector is hidden (always a GTIN piece product).
  bool get _barcodeLocked => widget.initialBarcode != null;

  @override
  void initState() {
    super.initState();
    if (widget.initialBarcode != null) {
      _skuCtrl.text = widget.initialBarcode!;
      _type = 'piece_gtin';
      // Opened from a scan → jump straight into the Arabic name so the owner
      // can type the name immediately (the barcode is already filled).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nameArFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _nameArCtrl.dispose();
    _nameEnCtrl.dispose();
    _skuCtrl.dispose();
    _costCtrl.dispose();
    _sellCtrl.dispose();
    _initialQtyCtrl.dispose();
    _initialWeightCtrl.dispose();
    _thresholdCtrl.dispose();
    _labelsCountCtrl.dispose();
    _piecesPerCartonCtrl.dispose();
    _cartonsCountCtrl.dispose();
    _categoryCtrl.dispose();
    _scaleCodeCtrl.dispose();
    _nameArFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة منتج جديد')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_barcodeLocked) ...[
                Text(
                  'نوع المنتج',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'piece_gtin',
                      label: Text('قطعة مع باركود'),
                    ),
                    ButtonSegment(
                      value: 'piece_internal',
                      label: Text('قطعة بدون باركود'),
                    ),
                    ButtonSegment(value: 'weight', label: Text('وزني')),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) => setState(() => _type = v.first),
                ),
                const SizedBox(height: 16),
              ],

              if (_type == 'piece_gtin')
                TextFormField(
                  controller: _skuCtrl,
                  readOnly: _barcodeLocked,
                  decoration: const InputDecoration(
                    labelText: 'الباركود',
                    hintText: 'امسح الباركود أو أدخله يدوياً',
                    prefixIcon: Icon(Icons.qr_code_scanner),
                  ),
                  validator: (v) =>
                      v?.isEmpty != false ? 'الباركود مطلوب' : null,
                ),
              if (_barcodeLocked) const SizedBox(height: 12),

              // Names side by side.
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nameArCtrl,
                      focusNode: _nameArFocus,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج (عربي)',
                        prefixIcon: Icon(Icons.text_fields),
                      ),
                      validator: (v) =>
                          v?.isEmpty != false ? 'الاسم مطلوب' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _nameEnCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج (إنجليزي) - اختياري',
                        prefixIcon: Icon(Icons.text_fields),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Prices side by side.
              Row(
                children: [
                  // Cost price hidden for untracked weight products.
                  if (_type != 'weight' || _tracksInventory) ...[
                    Expanded(
                      child: TextFormField(
                        controller: _costCtrl,
                        decoration: InputDecoration(
                          labelText: _type == 'weight'
                              ? 'سعر التكلفة للكيلو - اختياري'
                              : 'سعر التكلفة - اختياري',
                          prefixIcon: const Icon(Icons.monetization_on),
                        ),
                        keyboardType: TextInputType.number,
                        // Optional — defaults to 0 when left empty.
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: TextFormField(
                      controller: _sellCtrl,
                      decoration: InputDecoration(
                        labelText: _type == 'weight'
                            ? 'سعر البيع للكيلو'
                            : 'سعر البيع',
                        prefixIcon: const Icon(Icons.sell),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          v?.isEmpty != false ? 'سعر البيع مطلوب' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Initial quantity + low-stock threshold side by side (piece).
              if (_type != 'weight') ...[
                Row(
                  children: [
                    if (!_hasCarton) ...[
                      Expanded(
                        child: TextFormField(
                          controller: _initialQtyCtrl,
                          decoration: const InputDecoration(
                            labelText: 'الكمية الأولية (قطعة)',
                            prefixIcon: Icon(Icons.numbers),
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: TextFormField(
                        controller: _thresholdCtrl,
                        decoration: const InputDecoration(
                          labelText: 'حد الطلب المنخفض - اختياري',
                          prefixIcon: Icon(Icons.warning_amber),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              if (_type == 'weight') ...[
                const SizedBox(height: 4),
                Text(
                  'نوع المنتج الوزني',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _TrackingCard(
                        label: '📦 له مخزون',
                        subtitle: 'يخصم الكمية عند البيع',
                        selected: _tracksInventory,
                        onTap: () => setState(() => _tracksInventory = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TrackingCard(
                        label: '🧾 بدون مخزون',
                        subtitle: 'تسجيل بيع فقط',
                        selected: !_tracksInventory,
                        onTap: () => setState(() => _tracksInventory = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _tracksInventory
                      ? 'البرنامج يخصم الكمية الموزونة من رصيد الماركت تلقائياً عند كل بيع.'
                      : 'البرنامج يسجل البيع والسعر فقط، بدون التأثير على أي رصيد مخزون.',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
                if (_tracksInventory) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _initialWeightCtrl,
                    decoration: const InputDecoration(
                      labelText: 'الوزن الأولي (كجم)',
                      prefixIcon: Icon(Icons.monitor_weight),
                      hintText: 'مثال: 10.000',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _scaleCodeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'كود الميزان الإلكتروني (حتى 6 أرقام)',
                    prefixIcon: Icon(Icons.scale),
                    hintText: 'مثال: 7 أو 81',
                    helperText:
                        'أدخل الكود كما هو مبرمج في الميزان (مثل 7 أو 81). البرنامج يحوّله تلقائياً للصيغة الكاملة.',
                    helperMaxLines: 2,
                  ),
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  validator: (v) {
                    if (_type != 'weight') return null;
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) return 'كود الميزان مطلوب';
                    if (!RegExp(r'^\d{1,6}$').hasMatch(trimmed)) {
                      return 'الكود يجب أن يكون أرقام فقط (حتى 6 أرقام)';
                    }
                    return null;
                  },
                ),
              ],

              if (_type == 'piece_internal') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _labelsCountCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عدد الليبلات للطباعة',
                    prefixIcon: Icon(Icons.print),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],

              if (_type != 'weight') _buildCartonSection(),

              // Expiry + category side by side.
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildExpiryField()),
                  const SizedBox(width: 12),
                  Expanded(child: _buildCategoryField()),
                ],
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _type == 'piece_internal'
                              ? 'توليد باركود و إضافة'
                              : 'حفظ',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpiryField() {
    final hasDate = _expiryDate != null;
    final label = hasDate
        ? '${_expiryDate!.year}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.day.toString().padLeft(2, '0')}'
        : 'بدون تاريخ صلاحية';
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: _expiryDate ?? now.add(const Duration(days: 30)),
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 20),
              );
              if (picked != null) setState(() => _expiryDate = picked);
            },
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'تاريخ الصلاحية - اختياري',
                prefixIcon: Icon(Icons.event_outlined),
              ),
              child: Text(
                label,
                style: TextStyle(color: hasDate ? null : Colors.grey),
              ),
            ),
          ),
        ),
        if (hasDate)
          IconButton(
            tooltip: 'مسح التاريخ',
            icon: const Icon(Icons.clear, size: 20),
            onPressed: () => setState(() => _expiryDate = null),
          ),
      ],
    );
  }

  Widget _buildCategoryField() {
    final selected = _categoryCtrl.text.trim();
    return InkWell(
      onTap: () async {
        final picked = await showCategoryPicker(
          context,
          selected: selected.isEmpty ? null : selected,
        );
        if (picked != null) setState(() => _categoryCtrl.text = picked);
      },
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'الفئة',
          prefixIcon: Icon(Icons.category_outlined),
          suffixIcon: Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          selected.isEmpty ? 'اختر الفئة' : selected,
          style: TextStyle(
            color: selected.isEmpty ? Colors.grey : null,
            fontWeight: selected.isEmpty ? null : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildCartonSection() {
    final costP = MoneyUtils.parse(_costCtrl.text);
    final ppc = int.tryParse(_piecesPerCartonCtrl.text) ?? 0;
    final cartons = int.tryParse(_cartonsCountCtrl.text) ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: VelocityColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: VelocityColors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CheckboxListTile(
                value: _hasCarton,
                onChanged: (v) => setState(() => _hasCarton = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text(
                  '📦 هذا المنتج يأتي في كراتين',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (_hasCarton) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cartonsCountCtrl,
                        decoration: const InputDecoration(
                          labelText: 'عدد الكراتين',
                          prefixIcon: Icon(Icons.inventory),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _piecesPerCartonCtrl,
                        decoration: const InputDecoration(
                          labelText: 'عدد القطع في الكرتونة',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          if (!_hasCarton) return null;
                          final n = int.tryParse(v ?? '');
                          if (n == null || n < 2) return 'أدخل رقم 2 أو أكثر';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (cartons > 0 && ppc >= 2)
                  Text(
                    'الكمية الأولية الإجمالية: ${cartons * ppc} قطعة',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (ppc >= 2 && costP > 0)
                  Text(
                    'سعر الكرتونة (تكلفة): '
                    '${(cartonCost(ppc, costP) / 100).toStringAsFixed(2)} ج.م',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF16A34A),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final costP = MoneyUtils.parse(_costCtrl.text);
    final sellP = MoneyUtils.parse(_sellCtrl.text);

    if (sellP < costP) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('سعر البيع يجب أن يكون أكبر من أو يساوي سعر التكلفة'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    // Carton concept only applies to piece products that opted in.
    final piecesPerCarton = (_type != 'weight' && _hasCarton)
        ? int.tryParse(_piecesPerCartonCtrl.text)
        : null;
    // With carton mode on, the initial quantity is entered as cartons ×
    // pieces-per-carton instead of a flat piece count.
    final initialUnits = (_type != 'weight' && _hasCarton)
        ? (int.tryParse(_cartonsCountCtrl.text) ?? 0) * (piecesPerCarton ?? 0)
        : int.tryParse(_initialQtyCtrl.text);
    final category = _categoryCtrl.text.trim().isNotEmpty
        ? _categoryCtrl.text.trim()
        : null;

    String? error;
    if (_type == 'piece_gtin') {
      error = await ref
          .read(productProvider.notifier)
          .addProductWithBarcode(
            sku: _skuCtrl.text.trim(),
            nameAr: _nameArCtrl.text.trim(),
            nameEn: _nameEnCtrl.text.trim().isEmpty
                ? null
                : _nameEnCtrl.text.trim(),
            costPrice: costP,
            sellPrice: sellP,
            initialUnits: initialUnits,
            lowStockThreshold: int.tryParse(_thresholdCtrl.text),
            expiryDate: _expiryDate,
            piecesPerCarton: piecesPerCarton,
            category: category,
          );
    } else {
      error = await ref
          .read(productProvider.notifier)
          .addProduct(
            nameAr: _nameArCtrl.text.trim(),
            nameEn: _nameEnCtrl.text.trim().isEmpty
                ? null
                : _nameEnCtrl.text.trim(),
            type: _type,
            costPrice: costP,
            sellPrice: sellP,
            initialUnits: initialUnits,
            initialWeightKg: double.tryParse(_initialWeightCtrl.text),
            lowStockThreshold: int.tryParse(_thresholdCtrl.text),
            expiryDate: _expiryDate,
            piecesPerCarton: piecesPerCarton,
            category: category,
            scaleCode: _type == 'weight'
                ? _scaleCodeCtrl.text.trim().padLeft(6, '0')
                : null,
            tracksInventory: _type == 'weight' ? _tracksInventory : true,
          );
    }

    setState(() => _isSaving = false);

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }

    if (_type == 'piece_internal') {
      final labelCount = int.tryParse(_labelsCountCtrl.text) ?? 1;
      if (labelCount > 0) {
        final settings = ref.read(settingsProvider);
        final printerName = settings.labelPrinter;
        if (printerName.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('لم يتم تحديد طابعة ليبل في الإعدادات'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          final db = ref.read(databaseProvider);
          final inserted =
              await (db.select(db.products)
                    ..where((p) => p.nameAr.equals(_nameArCtrl.text.trim()))
                    ..orderBy([
                      (p) => OrderingTerm(
                        expression: p.createdAt,
                        mode: OrderingMode.desc,
                      ),
                    ])
                    ..limit(1))
                  .getSingleOrNull();

          if (inserted != null && mounted) {
            final labelData = LabelData(
              productName: inserted.nameAr,
              sku: inserted.sku,
              sellPrice: inserted.sellPrice,
              storeName: settings.storeName,
            );
            final labelPrinter = ref.read(labelPrinterProvider);
            final printErr = await labelPrinter.printLabels(
              context: context,
              printerName: printerName,
              data: labelData,
              count: labelCount,
            );
            if (printErr != null && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(printErr), backgroundColor: Colors.red),
              );
            }
          }
        }
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم إضافة المنتج بنجاح')));
    context.pop();
  }
}

class _TrackingCard extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _TrackingCard({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFD1FAE5)
              : VelocityColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFF059669)
                : VelocityColors.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected
                    ? const Color(0xFF065F46)
                    : VelocityColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: selected
                    ? const Color(0xFF059669)
                    : VelocityColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
