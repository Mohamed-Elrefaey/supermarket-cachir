// Shared body widget for the Goods Receiving flow.
// Used by both the full-screen `AddGoodsReceiptScreen` (Owner entry points)
// and the new POS-overlay `GoodsReceivingDialog`. Same state, same providers,
// same `goodsReceiptProvider.createReceipt` call — only the wrapping chrome
// differs.

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/carton_piece_input.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/products/presentation/product_notifier.dart';

import 'goods_receipt_notifier.dart';

class GrItem {
  Product product;
  int qtyUnits;

  /// Where this product's quantity will be stored — الماركت أو المخزن.
  String location;

  /// Optional expiry date for this received quantity (records a دفعة).
  DateTime? expiryDate;

  GrItem({
    required this.product,
    this.qtyUnits = 1,
    this.location = AppConstants.stockroomLocation,
    this.expiryDate,
  });
}

class GoodsReceivingBody extends ConsumerStatefulWidget {
  /// Called when the receipt has been saved successfully. Hosts (screen/dialog)
  /// use this to close themselves and surface a SnackBar to the parent surface.
  final void Function(String message)? onSuccess;

  /// True when the user wants to cancel; the host decides whether to confirm
  /// (e.g. the dialog confirms when [hasUnsavedItems] is true).
  final VoidCallback? onCancel;

  /// Whether to render an inner sticky footer with the Save button. The
  /// existing full-screen variant uses a `bottomNavigationBar` instead, so it
  /// passes `false`.
  final bool showInnerFooter;

  const GoodsReceivingBody({
    super.key,
    this.onSuccess,
    this.onCancel,
    this.showInnerFooter = true,
  });

  @override
  ConsumerState<GoodsReceivingBody> createState() => GoodsReceivingBodyState();
}

class GoodsReceivingBodyState extends ConsumerState<GoodsReceivingBody> {
  final _costCtrl = TextEditingController();
  final _items = <GrItem>[];
  bool _fromDrawer = false;
  bool _isSaving = false;

  bool get hasUnsavedItems => _items.isNotEmpty;

  @override
  void dispose() {
    _costCtrl.dispose();
    super.dispose();
  }

  Future<void> _addProduct() async {
    final result = await showDialog<GrItem>(
      context: context,
      builder: (_) => const _AddProductDialog(),
    );
    if (result != null) setState(() => _items.add(result));
  }

  /// Public entry point so external buttons (the dialog's sticky footer)
  /// can trigger save without duplicating logic.
  Future<void> submit() => _submit();

  Future<void> _submit() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أضف منتج واحد على الأقل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final userId = ref.read(authProvider).user?.id ?? 1;
    final totalCost = MoneyUtils.parse(_costCtrl.text);

    final error = await ref
        .read(goodsReceiptProvider.notifier)
        .createReceipt(
          totalCost: totalCost,
          fromDrawer: _fromDrawer,
          userId: userId,
          items: _items
              .map(
                (i) => ReceiptLineItem(
                  productId: i.product.id,
                  productName: i.product.nameAr,
                  qtyUnits: i.qtyUnits,
                  location: i.location,
                  expiryDate: i.expiryDate,
                ),
              )
              .toList(),
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }

    ref.invalidate(productProvider);
    if (widget.onSuccess != null) {
      widget.onSuccess!('✓ تم استلام البضاعة وتحديث المخزون');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ إذن الاستلام')));
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addProduct,
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('إضافة منتج'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _costCtrl,
                decoration: const InputDecoration(
                  labelText: 'التكلفة الإجمالية (مثلاً: 1500)',
                  prefixIcon: Icon(Icons.money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                title: const Text('من الدرج', style: TextStyle(fontSize: 14)),
                subtitle: const Text(
                  'يتم خصمها من الوردية',
                  style: TextStyle(fontSize: 11),
                ),
                value: _fromDrawer,
                onChanged: (v) => setState(() => _fromDrawer = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 64,
                        color: VelocityColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لم يتم إضافة منتجات بعد',
                        style: TextStyle(
                          color: VelocityColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: _items.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _items[i].product.nameAr,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'الكود: ${_items[i].product.sku}',
                                        style: TextStyle(
                                          color:
                                              VelocityColors.onSurfaceVariant,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () {
                                    if (_items[i].qtyUnits > 1) {
                                      setState(() => _items[i].qtyUnits--);
                                    }
                                  },
                                ),
                                Text(
                                  '${_items[i].qtyUnits}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () =>
                                      setState(() => _items[i].qtyUnits++),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      setState(() => _items.removeAt(i)),
                                  color: Colors.red.shade300,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // ── مكان التخزين لكل منتج ──
                            _LocationSelector(
                              location: _items[i].location,
                              onChanged: (loc) =>
                                  setState(() => _items[i].location = loc),
                            ),
                            const SizedBox(height: 6),
                            // ── تاريخ صلاحية اختياري (يسجّل دفعة) ──
                            Row(
                              children: [
                                Icon(
                                  Icons.event_outlined,
                                  size: 16,
                                  color: VelocityColors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _items[i].expiryDate == null
                                        ? 'بدون تاريخ صلاحية'
                                        : 'صلاحية: ${_items[i].expiryDate!.year}/${_items[i].expiryDate!.month.toString().padLeft(2, '0')}/${_items[i].expiryDate!.day.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _items[i].expiryDate == null
                                          ? VelocityColors.onSurfaceVariant
                                          : VelocityColors.onSurface,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate:
                                          _items[i].expiryDate ??
                                          now.add(const Duration(days: 30)),
                                      firstDate: DateTime(now.year - 1),
                                      lastDate: DateTime(now.year + 20),
                                    );
                                    if (picked != null) {
                                      setState(
                                        () => _items[i].expiryDate = picked,
                                      );
                                    }
                                  },
                                  child: Text(
                                    _items[i].expiryDate == null
                                        ? 'تحديد'
                                        : 'تغيير',
                                  ),
                                ),
                                if (_items[i].expiryDate != null)
                                  IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: () => setState(
                                      () => _items[i].expiryDate = null,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'إجمالي الأصناف: ${_items.length} منتج',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        if (widget.showInnerFooter)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : (widget.onCancel ?? () => Navigator.pop(context)),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        _isSaving
                            ? 'جاري الحفظ...'
                            : 'تأكيد الاستلام وتحديث المخزن',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Inner add-product dialog — verbatim from the original screen ──────────

class _AddProductDialog extends ConsumerStatefulWidget {
  const _AddProductDialog();

  @override
  ConsumerState<_AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends ConsumerState<_AddProductDialog> {
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _sellPriceCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  DateTime? _expiryDate;
  Product? _foundProduct;
  bool _isSearching = false;

  /// Destination stock location for this product (الماركت / المخزن).
  String _location = AppConstants.stockroomLocation;

  /// Total pieces resolved from the carton+piece stepper (carton products only).
  int _cartonTotalPieces = 0;

  bool get _foundIsCarton =>
      _foundProduct != null &&
      _foundProduct!.type != 'weight' &&
      hasCartonConcept(_foundProduct!.piecesPerCarton);

  /// Partial-match suggestions shown beneath the code field while the
  /// cashier types. Empty list = no dropdown rendered.
  List<Product> _suggestions = const [];

  /// Bumped before each async search; result ignored if the token changed
  /// while we were waiting (handles fast typing without debounce).
  int _searchToken = 0;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _sellPriceCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _onCodeChanged(String value) async {
    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _foundProduct = null;
        _suggestions = const [];
        _nameCtrl.text = '';
      });
      return;
    }
    final token = ++_searchToken;
    setState(() => _isSearching = true);

    final notifier = ref.read(goodsReceiptProvider.notifier);
    final results = await notifier.searchProducts(query);
    if (!mounted || token != _searchToken) return;

    // Exact SKU match → behave like the old code: auto-fill the name.
    final exact = results.where((p) => p.sku == query).toList();

    setState(() {
      _isSearching = false;
      if (exact.isNotEmpty) {
        _foundProduct = exact.first;
        _nameCtrl.text = exact.first.nameAr;
        _suggestions = const []; // exact match — no need for dropdown
      } else {
        _foundProduct = null;
        _nameCtrl.text = '';
        _suggestions = results;
      }
    });
  }

  void _pickSuggestion(Product p) {
    setState(() {
      _codeCtrl.text = p.sku;
      _foundProduct = p;
      _nameCtrl.text = p.nameAr;
      _suggestions = const [];
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'اختر تاريخ انتهاء الصلاحية',
      cancelText: 'إلغاء',
      confirmText: 'موافق',
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _confirm() async {
    final qty = _foundIsCarton
        ? _cartonTotalPieces
        : (int.tryParse(_qtyCtrl.text.trim()) ?? 0);
    if (qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل كمية صحيحة'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final notifier = ref.read(goodsReceiptProvider.notifier);
    Product product;

    if (_foundProduct != null) {
      product = _foundProduct!;
      if (_expiryDate != null) {
        final db = ref.read(databaseProvider);
        await (db.update(db.products)..where((p) => p.id.equals(product.id)))
            .write(ProductsCompanion(expiryDate: Value(_expiryDate)));
      }
    } else {
      final code = _codeCtrl.text.trim();
      final name = _nameCtrl.text.trim();
      if (code.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('أدخل الكود'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('أدخل اسم المنتج'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      final sellPrice = _sellPriceCtrl.text.trim().isEmpty
          ? 0
          : (double.tryParse(_sellPriceCtrl.text.trim()) ?? 0.0) * 100 ~/ 1;
      final id = await notifier.createProduct(name, code, sellPrice: sellPrice);
      product = Product(
        id: id,
        sku: code,
        nameAr: name,
        nameEn: null,
        type: 'piece_gtin',
        costPrice: 0,
        sellPrice: sellPrice,
        lowStockThreshold: null,
        piecesPerCarton: null,
        expiryDate: _expiryDate,
        tracksInventory: true,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    if (mounted) {
      Navigator.pop(
        context,
        GrItem(product: product, qtyUnits: qty, location: _location),
      );
    }
  }

  Widget _buildExpiryPicker() {
    return Column(
      children: [
        InkWell(
          onTap: _pickDate,
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'تاريخ انتهاء الصلاحية (اختياري)',
              prefixIcon: Icon(Icons.calendar_today),
              border: OutlineInputBorder(),
            ),
            child: Text(
              _expiryDate == null
                  ? 'اضغط لاختيار التاريخ'
                  : '${_expiryDate!.year}/${_expiryDate!.month.toString().padLeft(2, '0')}/${_expiryDate!.day.toString().padLeft(2, '0')}',
              style: TextStyle(
                color: _expiryDate == null
                    ? VelocityColors.onSurfaceVariant
                    : VelocityColors.onSurface,
              ),
            ),
          ),
        ),
        if (_expiryDate != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _expiryDate = null),
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('إلغاء التاريخ'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isExisting = _foundProduct != null;

    return AlertDialog(
      backgroundColor: VelocityColors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      title: const Text('إضافة منتج للإذن'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _codeCtrl,
              autofocus: true,
              onChanged: _onCodeChanged,
              decoration: InputDecoration(
                labelText: 'الكود / الباركود',
                hintText: 'امسح الباركود أو أدخله',
                prefixIcon: const Icon(Icons.qr_code_scanner),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : isExisting
                    ? const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 20,
                      )
                    : _codeCtrl.text.isNotEmpty
                    ? const Icon(
                        Icons.fiber_new,
                        color: Colors.orange,
                        size: 20,
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
            ),
            // ── Partial-match suggestions list ─────────────────────
            // Plain Column (not ListView) to avoid the "two scrollables
            // in the same axis" layout failure inside the AlertDialog's
            // SingleChildScrollView — which manifests as a blank dialog.
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: VelocityColors.outlineVariant),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _suggestions.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          color: VelocityColors.outlineVariant,
                        ),
                      InkWell(
                        onTap: () => _pickSuggestion(_suggestions[i]),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 18,
                                color: VelocityColors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _suggestions[i].nameAr,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'كود: ${_suggestions[i].sku}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: VelocityColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (isExisting) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: VelocityColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: VelocityColors.secondary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _foundProduct!.nameAr,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: VelocityColors.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'منتج موجود • سعر البيع: ${_foundProduct!.sellPrice / 100} ج.م',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!isExisting) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم المنتج',
                  prefixIcon: Icon(Icons.inventory_2),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sellPriceCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'سعر البيع (اختياري)',
                  prefixIcon: Icon(Icons.sell),
                  hintText: 'مثال: 15.50',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_foundIsCarton) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: VelocityColors.outlineVariant),
                ),
                child: Text(
                  'كل كرتونة: ${_foundProduct!.piecesPerCarton} قطعة',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocityColors.onSurface,
                  ),
                ),
              ),
              CartonPieceInput(
                piecesPerCarton: _foundProduct!.piecesPerCarton!,
                maxTotalPieces: 1 << 30, // receiving has no upper bound
                initialCartons: 0,
                initialLoosePieces: 0,
                onTotalPiecesChanged: (total) =>
                    setState(() => _cartonTotalPieces = total),
              ),
            ] else
              TextField(
                controller: _qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'الكمية',
                  prefixIcon: Icon(Icons.numbers),
                  border: OutlineInputBorder(),
                ),
              ),
            const SizedBox(height: 16),
            // ── مكان التخزين ──
            const Align(
              alignment: Alignment.centerRight,
              child: Text(
                'مكان التخزين',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 6),
            _LocationSelector(
              location: _location,
              onChanged: (loc) => setState(() => _location = loc),
            ),
            const SizedBox(height: 12),
            _buildExpiryPicker(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(onPressed: _confirm, child: const Text('إضافة')),
      ],
    );
  }
}

// ─── Per-product storage location selector (الماركت / المخزن) ──────────────

class _LocationSelector extends StatelessWidget {
  final String location;
  final ValueChanged<String> onChanged;

  const _LocationSelector({required this.location, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final stockroomColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8FB8FF)
        : const Color(0xFF1D4ED8);

    return Row(
      children: [
        Expanded(
          child: _LocationChip(
            label: 'الماركت',
            icon: Icons.storefront_outlined,
            selected: location == AppConstants.supermarketLocation,
            color: VelocityColors.secondary,
            onTap: () => onChanged(AppConstants.supermarketLocation),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _LocationChip(
            label: 'المخزن',
            icon: Icons.warehouse_outlined,
            selected: location == AppConstants.stockroomLocation,
            color: stockroomColor,
            onTap: () => onChanged(AppConstants.stockroomLocation),
          ),
        ),
      ],
    );
  }
}

class _LocationChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _LocationChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? color.withValues(alpha: 0.16)
          : VelocityColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : VelocityColors.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? color : VelocityColors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? color : VelocityColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
