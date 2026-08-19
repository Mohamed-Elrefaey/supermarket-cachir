import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/widgets/velocity_top_bar.dart';
import 'package:pos_supermarket/core/widgets/velocity_data_table.dart';
import 'package:pos_supermarket/core/widgets/common_widgets.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';

import 'add_product_screen.dart';
import 'edit_product_screen.dart';
import 'product_notifier.dart';

/// Current page in the products table (50 rows/page) — keeps the Material
/// DataTable from rendering thousands of rows at once.
final _productsPageProvider = StateProvider<int>((_) => 0);
const _productsPageSize = 50;

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  // Global barcode capture (scanner works without focusing the search field).
  final _barcodeBuffer = StringBuffer();
  Timer? _barcodeTimer;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _barcodeTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    // Ignore scans while a dialog (add/edit/import) is open on top of us.
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    // The search field, when focused, types normally (and submits on Enter).
    if (_searchFocusNode.hasFocus) return false;
    // Any other focused field (e.g. a dialog's input) keeps its keys.
    final pf = FocusManager.instance.primaryFocus;
    if (pf != null && pf is! FocusScopeNode && pf != _searchFocusNode) {
      return false;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final barcode = _barcodeBuffer.toString().trim();
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      if (barcode.isNotEmpty) {
        _processScannedBarcode(barcode);
        return true;
      }
      return false;
    }

    final char = event.character;
    if (char != null && char.isNotEmpty && !_isModifierKey(event.logicalKey)) {
      _barcodeBuffer.write(char);
      _barcodeTimer?.cancel();
      _barcodeTimer = Timer(
        const Duration(milliseconds: 200),
        () => _barcodeBuffer.clear(),
      );
      return true;
    }
    return false;
  }

  bool _isModifierKey(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.shift ||
      key == LogicalKeyboardKey.control ||
      key == LogicalKeyboardKey.alt ||
      key == LogicalKeyboardKey.meta;

  /// Runs a scanned/typed barcode through the search. Each tab is independent:
  /// the current tab is kept (no forced switch) and the search stays within it.
  /// The "add product" prompt only appears on the barcode tab (منتجات جاهزه),
  /// where scanned GTIN products belong.
  Future<void> _processScannedBarcode(
    String barcode, {
    bool isScan = true,
  }) async {
    final code = barcode.trim();
    if (code.isEmpty) return;

    // Show it in the search box (replacing whatever was there) and filter
    // within whatever tab the user is currently on.
    _searchController.text = code;
    ref.read(_productsPageProvider.notifier).state = 0;
    ref.read(productProvider.notifier).search(code);

    // Registration-by-barcode only applies to the "منتجات جاهزه" (GTIN) tab.
    final currentTab = ref.read(productProvider).typeFilter;
    if (currentTab != 'piece_gtin') return;

    // Auto-offer registration for scans, or for manually-entered barcodes
    // (all-digit codes) — not for partial name searches.
    final looksLikeBarcode = RegExp(r'^\d{6,}$').hasMatch(code);
    if (!isScan && !looksLikeBarcode) return;

    final existing = await ref.read(productDaoProvider).getBySku(code);
    if (existing == null && mounted) {
      await _showAddProductDialog(context, barcode: code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productProvider);

    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: Column(
        children: [
          VelocityTopBar(
            title: 'المنتجات',
            actions: [
              _TopBarIcon(
                icon: Icons.file_upload_outlined,
                tooltip: 'استيراد من إكسل',
                onTap: () => _importFromExcel(context, ref),
              ),
              const SizedBox(width: 4),
              _TopBarIcon(
                icon: Icons.file_download_outlined,
                tooltip: 'تصدير إلى إكسل',
                onTap: () => _exportToExcel(context, ref),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    _TabItem(
                      label: 'منتجات جاهزه',
                      isActive: state.typeFilter == 'piece_gtin',
                      onTap: () {
                        ref.read(_productsPageProvider.notifier).state = 0;
                        ref
                            .read(productProvider.notifier)
                            .filterByType('piece_gtin');
                      },
                    ),
                    const SizedBox(width: 24),
                    _TabItem(
                      label: 'بدون باركود',
                      isActive: state.typeFilter == 'piece_internal',
                      onTap: () {
                        ref.read(_productsPageProvider.notifier).state = 0;
                        ref
                            .read(productProvider.notifier)
                            .filterByType('piece_internal');
                      },
                    ),
                    const SizedBox(width: 24),
                    _TabItem(
                      label: 'وزن',
                      isActive: state.typeFilter == 'weight',
                      onTap: () {
                        ref.read(_productsPageProvider.notifier).state = 0;
                        ref
                            .read(productProvider.notifier)
                            .filterByType('weight');
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const LoadingSkeleton()
                : state.error != null
                ? ErrorState(
                    message: state.error!,
                    onRetry: () => ref.read(productProvider.notifier).load(),
                  )
                : Column(
                    children: [
                      // Search bar is ALWAYS visible — even with no results —
                      // so the field never disappears mid-typing.
                      _searchBar(ref),
                      Expanded(
                        child: state.filteredProducts.isEmpty
                            ? Center(
                                child: Text(
                                  'لا توجد منتجات مطابقة',
                                  style: TextStyle(
                                    color: VelocityColors.onSurfaceVariant,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                              )
                            : _buildContent(context, ref, state),
                      ),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-product',
        onPressed: () => _showAddProductDialog(context),
        backgroundColor: VelocityColors.secondaryContainer,
        foregroundColor: VelocityColors.onSecondaryContainer,
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
    );
  }

  /// Shows the add/edit product screens as an on-screen dialog instead of
  /// navigating to a full page. `useRootNavigator: false` is required here:
  /// this screen lives inside the admin ShellRoute's own nested Navigator,
  /// and go_router's `context.pop()` (used by both screens to close after
  /// save/delete) only pops that nested Navigator — so the dialog must be
  /// pushed onto the same one, not the app's root Navigator.
  Future<void> _showAddProductDialog(BuildContext context, {String? barcode}) {
    final w = (MediaQuery.of(context).size.width * 0.78).clamp(900.0, 1280.0);
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: w.toDouble(),
          height: MediaQuery.of(context).size.height * 0.94,
          child: AddProductScreen(initialBarcode: barcode),
        ),
      ),
    );
  }

  Future<void> _showEditProductDialog(BuildContext context, int id) {
    final w = (MediaQuery.of(context).size.width * 0.78).clamp(900.0, 1280.0);
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          width: w.toDouble(),
          height: MediaQuery.of(context).size.height * 0.94,
          child: EditProductScreen(id: id),
        ),
      ),
    );
  }

  /// Quick price-only editor — opened by tapping a product row.
  Future<void> _showPriceEditDialog(BuildContext context, Product p) {
    return showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (_) => _PriceEditDialog(product: p),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Product p) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'حذف المنتج',
      content: 'هل أنت متأكد من حذف "${p.nameAr}"؟',
      confirmLabel: 'حذف',
      confirmColor: Colors.red,
    );
    if (ok != true) return;
    final err = await ref.read(productProvider.notifier).deleteProduct(p.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'تم حذف المنتج'),
        backgroundColor: err != null ? Colors.red : null,
      ),
    );
  }

  Future<void> _importFromExcel(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 16),
            Text(
              'جاري الاستيراد...',
              style: TextStyle(fontFamily: 'NotoSansArabic'),
            ),
          ],
        ),
      ),
    );

    ExcelImportResult? result;
    String? failure;
    try {
      result = await ref.read(productProvider.notifier).importFromExcel();
    } catch (e) {
      failure = 'فشل الاستيراد: $e';
    }

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(failure), backgroundColor: Colors.red),
      );
      return;
    }
    if (result == null) return; // User cancelled the file picker.

    final parts = <String>[
      if (result.inserted > 0) 'تم إضافة ${result.inserted} منتج',
      if (result.updated > 0) 'تم تحديث ${result.updated} منتج',
      if (result.skipped > 0) 'تم تخطي ${result.skipped} صف (بدون باركود/اسم)',
      if (result.errors.isNotEmpty) '${result.errors.length} خطأ',
    ];
    final message = parts.isEmpty
        ? 'لا توجد بيانات صالحة للاستيراد'
        : parts.join(' • ');

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: result.errors.isEmpty ? null : Colors.orange,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _exportToExcel(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(productProvider.notifier).exportToExcel();
    if (!context.mounted) return;
    if (result == null) return; // cancelled
    final failed = result.startsWith('فشل');
    messenger.showSnackBar(
      SnackBar(
        content: Text(failed ? result : 'تم تصدير المنتجات إلى:\n$result'),
        backgroundColor: failed ? Colors.red : null,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Widget _searchBar(WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        ),
        child: SizedBox(
          height: 48,
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'امسح الباركود أو ابحث بالاسم...',
              hintStyle: TextStyle(
                color: VelocityColors.onSurfaceVariant,
                fontFamily: 'NotoSansArabic',
              ),
              prefixIcon: Icon(
                Icons.qr_code_scanner,
                color: VelocityColors.secondary,
              ),
              filled: true,
              fillColor: VelocityColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(100),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(100),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(100),
                borderSide: BorderSide(color: VelocityColors.secondary),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
            ),
            onChanged: (v) {
              ref.read(_productsPageProvider.notifier).state = 0;
              ref.read(productProvider.notifier).search(v);
            },
            // Enter (or a scanner ending in Enter) on a typed code: if no
            // product matches it, offer to register it.
            onSubmitted: (v) => _processScannedBarcode(v, isScan: false),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    ProductState state,
  ) {
    final total = state.filteredProducts.length;
    final pageCount = (total / _productsPageSize).ceil().clamp(1, 1 << 30);
    final page = ref.watch(_productsPageProvider).clamp(0, pageCount - 1);
    final start = page * _productsPageSize;
    final visible = state.filteredProducts
        .skip(start)
        .take(_productsPageSize)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        VelocityDataTable(
          columnSpacing: 20,
          showCheckboxColumn: false,
          columns: const [
            DataColumn(label: Text('الاسم')),
            DataColumn(label: Text('الكود')),
            DataColumn(label: Text('النوع')),
            DataColumn(label: Text('سعر التكلفة')),
            DataColumn(label: Text('سعر البيع')),
            DataColumn(label: Text('')),
          ],
          rows: visible.map((p) {
            final typeLabel = switch (p.type) {
              'piece_gtin' => 'قطعة',
              'piece_internal' => 'قطعة (داخلي)',
              'weight' => 'وزني',
              _ => p.type,
            };
            return DataRow(
              // Tapping the row → quick price editor. The pencil → full edit.
              onSelectChanged: (_) => _showPriceEditDialog(context, p),
              cells: [
                DataCell(
                  Text(
                    p.nameAr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(
                  p.type == 'weight' && p.scaleCode != null
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('⚖️ ', style: TextStyle(fontSize: 14)),
                            Text(
                              (int.tryParse(p.scaleCode!)?.toString()) ??
                                  p.scaleCode!,
                              style: const TextStyle(
                                fontFamily: 'IBM Plex Mono',
                              ),
                            ),
                          ],
                        )
                      : Text(
                          p.sku,
                          style: const TextStyle(fontFamily: 'IBM Plex Mono'),
                        ),
                ),
                DataCell(Text(typeLabel)),
                DataCell(Text(MoneyUtils.format(p.costPrice))),
                DataCell(
                  Text(
                    MoneyUtils.format(p.sellPrice),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: VelocityColors.secondary,
                    ),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        tooltip: 'تعديل المنتج',
                        onPressed: () => _showEditProductDialog(context, p.id),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Colors.red,
                        ),
                        tooltip: 'حذف المنتج',
                        onPressed: () => _confirmDelete(context, p),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
          footer: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                total == 0
                    ? 'إجمالي المنتجات: 0'
                    : 'عرض ${start + 1}–${start + visible.length} من $total  •  صفحة ${page + 1}/$pageCount',
                style: TextStyle(
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: page > 0
                        ? () => ref.read(_productsPageProvider.notifier).state =
                              page - 1
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: VelocityColors.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'السابق',
                        style: TextStyle(
                          color: page > 0
                              ? VelocityColors.onSurfaceVariant
                              : VelocityColors.outlineVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: page < pageCount - 1
                        ? () => ref.read(_productsPageProvider.notifier).state =
                              page + 1
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: page < pageCount - 1
                            ? VelocityColors.secondaryContainer
                            : VelocityColors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'التالي',
                        style: TextStyle(
                          color: page < pageCount - 1
                              ? VelocityColors.onSecondaryContainer
                              : VelocityColors.onSurfaceVariant,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _TabItem({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? VelocityColors.secondary : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: VelocityColors.onPrimary,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

/// A compact icon button styled for the dark top bar.
class _TopBarIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _TopBarIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: VelocityColors.surfaceContainerHighest.withAlpha(25),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Icon(icon, color: VelocityColors.onPrimary, size: 20),
        ),
      ),
    );
  }
}

/// Small dialog to edit only a product's cost & sell price (opened by tapping
/// the product row, as opposed to the full edit screen behind the pencil).
class _PriceEditDialog extends ConsumerStatefulWidget {
  final Product product;
  const _PriceEditDialog({required this.product});

  @override
  ConsumerState<_PriceEditDialog> createState() => _PriceEditDialogState();
}

class _PriceEditDialogState extends ConsumerState<_PriceEditDialog> {
  late final TextEditingController _costCtrl;
  late final TextEditingController _sellCtrl;
  final _sellFocus = FocusNode();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _costCtrl = TextEditingController(
      text: MoneyUtils.formatInvoice(widget.product.costPrice),
    );
    _sellCtrl = TextEditingController(
      text: MoneyUtils.formatInvoice(widget.product.sellPrice),
    );
    // Select the whole sell-price value whenever it gains focus, so the first
    // keystroke replaces the old price instead of appending to it.
    _sellFocus.addListener(() {
      if (_sellFocus.hasFocus) {
        _sellCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _sellCtrl.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _sellCtrl.dispose();
    _sellFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cost = MoneyUtils.parse(_costCtrl.text);
    final sell = MoneyUtils.parse(_sellCtrl.text);
    setState(() => _saving = true);
    final err = await ref
        .read(productProvider.notifier)
        .updatePrices(
          widget.product.id,
          costPrice: cost,
          sellPrice: sell,
          oldSellPrice: widget.product.sellPrice,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    final messenger = ScaffoldMessenger.of(context);
    if (err != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.red),
      );
    } else {
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم تحديث السعر')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'تعديل سعر: ${widget.product.nameAr}',
        style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansArabic'),
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'سعر التكلفة',
                prefixIcon: Icon(Icons.monetization_on),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sellCtrl,
              focusNode: _sellFocus,
              autofocus: true,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'سعر البيع',
                prefixIcon: Icon(Icons.sell),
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
          onPressed: _saving ? null : _save,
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
