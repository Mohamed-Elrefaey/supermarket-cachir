import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/printing/label_printer.dart';
import 'package:pos_supermarket/core/printing/label_widget.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/features/products/presentation/category_picker_sheet.dart';
import 'package:pos_supermarket/core/widgets/common_widgets.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

import 'product_notifier.dart';

class EditProductScreen extends ConsumerStatefulWidget {
  final int id;
  const EditProductScreen({super.key, required this.id});

  @override
  ConsumerState<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends ConsumerState<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameArCtrl = TextEditingController();
  final _nameEnCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _sellCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController();
  final _piecesPerCartonCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _scaleCodeCtrl = TextEditingController();
  final _stockroomQtyCtrl = TextEditingController();
  final _marketQtyCtrl = TextEditingController();
  final _batchQtyCtrl = TextEditingController();
  DateTime? _expiryDate;
  DateTime? _batchExpiry;
  List<ProductBatch> _batches = const [];
  bool _tracksInventory = true;
  bool _originalTracksInventory = true;
  bool _hasCarton = false;
  bool _isSaving = false;
  Product? _product;
  int _oldSellPrice = 0;
  int _oldPiecesPerCarton = 0;
  String _originalScaleCode = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read<AppDatabase>(databaseProvider);
    final products = await (db.select(
      db.products,
    )..where((final p) => p.id.equals(widget.id))).get();
    if (products.isEmpty) return;

    final product = products.first;
    _product = product;
    _nameArCtrl.text = product.nameAr;
    _nameEnCtrl.text = product.nameEn ?? '';
    _costCtrl.text = MoneyUtils.formatInvoice(product.costPrice);
    _sellCtrl.text = MoneyUtils.formatInvoice(product.sellPrice);
    _oldSellPrice = product.sellPrice;
    _thresholdCtrl.text = (product.lowStockThreshold ?? 10).toString();
    _hasCarton = (product.piecesPerCarton ?? 0) >= 2;
    _oldPiecesPerCarton = product.piecesPerCarton ?? 0;
    if (_hasCarton) {
      _piecesPerCartonCtrl.text = product.piecesPerCarton.toString();
    }
    _categoryCtrl.text = product.category ?? '';
    // De-pad for display: "000007" → "7" so the owner sees what they entered.
    final rawCode = product.scaleCode;
    final displayCode = rawCode != null
        ? (int.tryParse(rawCode)?.toString() ?? rawCode)
        : '';
    _scaleCodeCtrl.text = displayCode;
    _originalScaleCode = displayCode;
    _tracksInventory = product.tracksInventory;
    _originalTracksInventory = product.tracksInventory;
    _expiryDate = product.expiryDate;

    // Load current stock balances so the owner can adjust them inline.
    final isWeight = product.type == 'weight';
    final stockDao = ref.read(stockDaoProvider);
    final srBal = await stockDao.getBalance(
      product.id,
      AppConstants.stockroomLocation,
    );
    final smBal = await stockDao.getBalance(
      product.id,
      AppConstants.supermarketLocation,
    );
    if (isWeight) {
      _stockroomQtyCtrl.text = ((srBal?.quantityGrams ?? 0) / 1000)
          .toStringAsFixed(3);
      _marketQtyCtrl.text = ((smBal?.quantityGrams ?? 0) / 1000)
          .toStringAsFixed(3);
    } else {
      _stockroomQtyCtrl.text = (srBal?.quantityUnits ?? 0).toString();
      _marketQtyCtrl.text = (smBal?.quantityUnits ?? 0).toString();
    }

    _batches = await ref.read(batchDaoProvider).getByProduct(product.id);

    setState(() {});
  }

  Future<void> _reloadBatches() async {
    _batches = await ref.read(batchDaoProvider).getByProduct(widget.id);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameArCtrl.dispose();
    _nameEnCtrl.dispose();
    _costCtrl.dispose();
    _sellCtrl.dispose();
    _thresholdCtrl.dispose();
    _piecesPerCartonCtrl.dispose();
    _categoryCtrl.dispose();
    _scaleCodeCtrl.dispose();
    _stockroomQtyCtrl.dispose();
    _marketQtyCtrl.dispose();
    _batchQtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تعديل المنتج')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('تعديل: ${_product!.nameAr}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الكود: ${_product!.sku}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'النوع: ${_product!.type}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              // Names side by side.
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nameArCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج (عربي)',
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
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Prices side by side.
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _costCtrl,
                      decoration: InputDecoration(
                        labelText: _product?.type == 'weight'
                            ? 'سعر التكلفة للكيلو'
                            : 'سعر التكلفة',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _sellCtrl,
                      decoration: InputDecoration(
                        labelText: _product?.type == 'weight'
                            ? 'سعر البيع للكيلو'
                            : 'سعر البيع',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Low-stock threshold + expiry date side by side.
              if (_product!.type != 'weight')
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _thresholdCtrl,
                        decoration: const InputDecoration(
                          labelText: 'حد الطلب المنخفض',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _buildExpiryField()),
                  ],
                )
              else
                _buildExpiryField(),
              const SizedBox(height: 12),

              if (_product!.type != 'weight') _buildCartonSection(),

              // Stock quantities — hidden only for untracked weight products.
              if (_product!.type != 'weight' || _tracksInventory)
                _buildStockSection(),

              const SizedBox(height: 12),
              _buildBatchesSection(),

              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final sel = _categoryCtrl.text.trim();
                  final picked = await showCategoryPicker(
                    context,
                    selected: sel.isEmpty ? null : sel,
                  );
                  if (picked != null) {
                    setState(() => _categoryCtrl.text = picked);
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'الفئة',
                    prefixIcon: Icon(Icons.category_outlined),
                    suffixIcon: Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(
                    _categoryCtrl.text.trim().isEmpty
                        ? 'اختر الفئة'
                        : _categoryCtrl.text.trim(),
                    style: TextStyle(
                      color: _categoryCtrl.text.trim().isEmpty
                          ? Colors.grey
                          : null,
                      fontWeight: _categoryCtrl.text.trim().isEmpty
                          ? null
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),

              if (_product!.type == 'weight') ...[
                const SizedBox(height: 12),
                Text(
                  'نوع التتبع',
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
                if (_tracksInventory != _originalTracksInventory) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VelocityColors.warningContainer,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: VelocityColors.warning),
                    ),
                    child: Text(
                      _tracksInventory
                          ? '⚠️ تغيير إلى "له مخزون" يعني أن البيعات القادمة ستخصم من الرصيد. '
                                'المنتج سيبدأ برصيد صفر — أضف المخزون عبر استقبال البضاعة.'
                          : '⚠️ تغيير إلى "بدون مخزون" سيُخفي المنتج من لوحة المخزون '
                                'ولن يُخصم أي كمية بعد الآن. الرصيد الحالي يبقى محفوظاً في السجل.',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.onWarningContainer,
                      ),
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
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) return 'كود الميزان مطلوب';
                    if (!RegExp(r'^\d{1,6}$').hasMatch(trimmed)) {
                      return 'الكود يجب أن يكون أرقام فقط (حتى 6 أرقام)';
                    }
                    return null;
                  },
                ),
                // Warn the owner that changing the code requires re-programming
                // the physical scale as well.
                if (_scaleCodeCtrl.text.trim().isNotEmpty &&
                    _scaleCodeCtrl.text.trim() != _originalScaleCode) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VelocityColors.warningContainer,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: VelocityColors.warning),
                    ),
                    child: Text(
                      '⚠️ تغيير هذا الكود يتطلب إعادة برمجة نفس الكود الجديد في '
                      'الميزان الإلكتروني فعلياً، وإلا لن يتعرف البرنامج على '
                      'المنتج عند المسح.',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.onWarningContainer,
                      ),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _isSaving ? null : _delete,
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text(
                          'حذف',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () => _printLabel(context),
                        icon: const Icon(Icons.print, color: Color(0xFF006C49)),
                        label: const Text(
                          'طباعة ليبل',
                          style: TextStyle(color: Color(0xFF006C49)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('حفظ التغييرات'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _printLabel(BuildContext context) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.labelPrinter;
    if (printerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لم يتم تحديد طابعة ليبل في الإعدادات'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final qtyCtrl = TextEditingController(text: '1');
    final qty = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('طباعة ليبل'),
          content: TextField(
            controller: qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'عدد الليبلات'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(ctx).pop(int.tryParse(qtyCtrl.text) ?? 1),
              child: const Text('طباعة'),
            ),
          ],
        ),
      ),
    );
    qtyCtrl.dispose();
    if (qty == null || qty <= 0 || _product == null) return;

    final labelData = LabelData(
      productName: _product!.nameAr,
      sku: _product!.sku,
      sellPrice: _product!.sellPrice,
      storeName: settings.storeName,
    );
    final labelPrinter = ref.read(labelPrinterProvider);
    final err = await labelPrinter.printLabels(
      context: context,
      printerName: printerName,
      data: labelData,
      count: qty,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم طباعة $qty ليبل'),
          backgroundColor: const Color(0xFF006C49),
        ),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'حذف المنتج',
      content: 'هل أنت متأكد من حذف "${_product?.nameAr ?? ''}"؟',
      confirmLabel: 'حذف',
      confirmColor: Colors.red,
    );
    if (confirmed != true) return;

    setState(() => _isSaving = true);
    final error = await ref
        .read(productProvider.notifier)
        .deleteProduct(widget.id);
    setState(() => _isSaving = false);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حذف المنتج')));
      context.pop();
    }
  }

  Widget _buildBatchesSection() {
    final isWeight = _product!.type == 'weight';
    final unit = isWeight ? 'كجم' : 'قطعة';
    String qtyOf(ProductBatch b) => isWeight
        ? '${(b.quantityGrams / 1000).toStringAsFixed(3)} كجم'
        : '${b.quantityUnits} قطعة';
    String dateOf(DateTime d) =>
        '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

    return Material(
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
            const Text(
              '🗓️ دفعات الصلاحية (كميات بتواريخ مختلفة)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              'سجّل كل كمية بتاريخ صلاحيتها. تظهر في تبويب "الصلاحية" ويتم '
              'خصمها عند البيع من الأقرب انتهاءً أولاً.',
              style: TextStyle(
                fontSize: 12,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (_batches.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'لا توجد دفعات مسجلة',
                  style: TextStyle(
                    fontSize: 13,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              )
            else
              ..._batches.map(
                (b) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event,
                        size: 16,
                        color: VelocityColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${qtyOf(b)}  •  ${dateOf(b.expiryDate)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Colors.red,
                        ),
                        tooltip: 'حذف الدفعة',
                        onPressed: () => _deleteBatch(b.id),
                      ),
                    ],
                  ),
                ),
              ),
            const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _batchQtyCtrl,
                    decoration: InputDecoration(
                      labelText: 'الكمية ($unit)',
                      isDense: true,
                    ),
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: isWeight,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: now.add(const Duration(days: 30)),
                        firstDate: DateTime(now.year - 1),
                        lastDate: DateTime(now.year + 20),
                      );
                      if (picked != null) setState(() => _batchExpiry = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'تاريخ الصلاحية',
                        isDense: true,
                      ),
                      child: Text(
                        _batchExpiry == null ? 'اختر' : dateOf(_batchExpiry!),
                        style: TextStyle(
                          color: _batchExpiry == null ? Colors.grey : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  tooltip: 'إضافة دفعة',
                  onPressed: _addBatch,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addBatch() async {
    final ok = await _commitPendingBatch(showError: true);
    if (ok) await _reloadBatches();
  }

  /// Inserts the batch currently typed in the add-row (qty + expiry) if valid.
  /// Returns true if a batch was inserted. When [showError] is true, an empty
  /// or invalid entry surfaces a warning; otherwise it's silently skipped
  /// (used by Save, where an empty batch row is normal).
  Future<bool> _commitPendingBatch({bool showError = false}) async {
    final isWeight = _product!.type == 'weight';
    final raw = _batchQtyCtrl.text.trim();
    final qty = isWeight
        ? ((double.tryParse(raw) ?? 0) * 1000).round()
        : (int.tryParse(raw) ?? 0);

    if (qty <= 0 || _batchExpiry == null) {
      // Nothing typed → not an error during Save.
      if (raw.isEmpty && _batchExpiry == null) return false;
      if (showError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('أدخل كمية صحيحة وتاريخ صلاحية'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return false;
    }

    await ref
        .read(batchDaoProvider)
        .insertBatch(
          ProductBatchesCompanion.insert(
            productId: widget.id,
            expiryDate: _batchExpiry!,
            quantityUnits: Value(isWeight ? 0 : qty),
            quantityGrams: Value(isWeight ? qty : 0),
          ),
        );
    _batchQtyCtrl.clear();
    _batchExpiry = null;
    return true;
  }

  Future<void> _deleteBatch(int id) async {
    await ref.read(batchDaoProvider).deleteBatch(id);
    await _reloadBatches();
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

  Widget _buildStockSection() {
    final isWeight = _product!.type == 'weight';
    final unitLabel = isWeight ? 'كجم' : 'قطعة';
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
              const Text(
                '📦 كمية المخزون',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockroomQtyCtrl,
                      decoration: InputDecoration(
                        labelText: 'الكمية في المخزن ($unitLabel)',
                        prefixIcon: const Icon(Icons.warehouse_outlined),
                      ),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: isWeight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _marketQtyCtrl,
                      decoration: InputDecoration(
                        labelText: 'الكمية في الماركت ($unitLabel)',
                        prefixIcon: const Icon(Icons.storefront_outlined),
                      ),
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: isWeight,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartonSection() {
    final costP = MoneyUtils.parse(_costCtrl.text);
    final ppc = int.tryParse(_piecesPerCartonCtrl.text) ?? 0;
    final changed = _hasCarton && ppc >= 2 && ppc != _oldPiecesPerCarton;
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
                TextFormField(
                  controller: _piecesPerCartonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'عدد القطع في الكرتونة',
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
                const SizedBox(height: 8),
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
                if (changed) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VelocityColors.warningContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '⚠️ تغيير عدد القطع في الكرتونة سيؤثر على طريقة عرض '
                      'المخزون. الكمية الفعلية بالقطع لن تتغير.',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.onWarningContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    // Commit a batch the user typed but didn't add with the "+" button, so
    // pressing "حفظ التغييرات" still saves it.
    await _commitPendingBatch();

    final piecesPerCarton = (_product!.type != 'weight' && _hasCarton)
        ? int.tryParse(_piecesPerCartonCtrl.text)
        : null;
    final category = _categoryCtrl.text.trim().isNotEmpty
        ? _categoryCtrl.text.trim()
        : null;

    final isWeight = _product!.type == 'weight';
    final error = await ref
        .read(productProvider.notifier)
        .updateProduct(
          widget.id,
          nameAr: _nameArCtrl.text.trim(),
          nameEn: _nameEnCtrl.text.trim().isEmpty
              ? null
              : _nameEnCtrl.text.trim(),
          costPrice: MoneyUtils.parse(_costCtrl.text),
          sellPrice: MoneyUtils.parse(_sellCtrl.text),
          oldSellPrice: _oldSellPrice,
          lowStockThreshold: int.tryParse(_thresholdCtrl.text),
          expiryDate: _expiryDate,
          piecesPerCarton: piecesPerCarton,
          category: category,
          isWeightProduct: isWeight,
          scaleCode: isWeight
              ? _scaleCodeCtrl.text.trim().padLeft(6, '0')
              : null,
          tracksInventory: isWeight ? _tracksInventory : true,
        );

    // Persist stock-quantity edits (skipped for untracked weight products,
    // whose stock fields are hidden). For weight products the fields are in
    // kg → converted to grams; for piece products they're plain unit counts.
    if (error == null && (!isWeight || _tracksInventory)) {
      final stockroom = isWeight
          ? ((double.tryParse(_stockroomQtyCtrl.text) ?? 0) * 1000).round()
          : (int.tryParse(_stockroomQtyCtrl.text) ?? 0);
      final market = isWeight
          ? ((double.tryParse(_marketQtyCtrl.text) ?? 0) * 1000).round()
          : (int.tryParse(_marketQtyCtrl.text) ?? 0);
      await ref
          .read(productProvider.notifier)
          .setStockBalances(
            widget.id,
            isWeight: isWeight,
            stockroom: stockroom,
            supermarket: market,
          );
    }

    setState(() => _isSaving = false);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ التغييرات')));
      context.pop();
    }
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
