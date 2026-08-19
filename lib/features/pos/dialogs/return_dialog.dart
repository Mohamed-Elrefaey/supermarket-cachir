import 'dart:async';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/theme/app_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/data/db/daos/returns_dao.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_notifier.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

const _reasonOptions = <String>[
  'منتج معيب أو تالف',
  'لم يعجب العميل',
  'خطأ في الطلب',
  'انتهاء الصلاحية',
  'أخرى',
];

class _LineVM {
  final InvoiceLine line;
  final int returnableUnits;
  final int returnableGrams;
  final bool isWeight;

  bool checked = false;
  int qtyUnits = 0;
  int qtyGrams = 0;

  _LineVM({
    required this.line,
    required this.returnableUnits,
    required this.returnableGrams,
    required this.isWeight,
  });

  bool get isFullyReturned =>
      isWeight ? returnableGrams <= 0 : returnableUnits <= 0;

  int get lineValue => isWeight
      ? (qtyGrams * line.unitPrice) ~/ 1000
      : qtyUnits * line.unitPrice;
}

/// POS-overlay return (مرتجع) dialog. POS-only — no route alias.
class ReturnDialog extends ConsumerStatefulWidget {
  /// Fired AFTER the dialog has been popped on success.
  /// Lets the POS screen show its own SnackBar.
  final void Function(String message)? onSuccess;

  const ReturnDialog({super.key, this.onSuccess});

  @override
  ConsumerState<ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends ConsumerState<ReturnDialog> {
  final _searchCtrl = TextEditingController();
  late final FocusNode _searchFocus;

  final _barcodeBuffer = StringBuffer();
  Timer? _barcodeTimer;

  // ── live-search (autocomplete) state ──────────────────────────────────────
  final LayerLink _searchLink = LayerLink();
  OverlayEntry? _suggestOverlay;
  Timer? _debounce;
  List<InvoiceSearchResult> _results = const [];
  bool _liveSearching = false;
  bool _searchedOnce = false; // distinguishes "no results yet" from "no match"
  int _highlight = -1; // keyboard-highlighted row (-1 = none)
  DateTime _lastInputTime = DateTime.now();
  static const int _searchLimit = 5;

  Invoice? _invoice;
  List<_LineVM> _lines = const [];
  String? _selectedReason;
  bool _searching = false;
  bool _submitting = false;
  String? _error;
  String _alreadyReturnedNote = '';

  // ── lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    // onKeyEvent on the field's own focus node lets us intercept the arrow /
    // Enter / Esc keys for dropdown navigation while the field is focused.
    _searchFocus = FocusNode(onKeyEvent: _onSearchFieldKey);
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _barcodeTimer?.cancel();
    _debounce?.cancel();
    _removeSuggestOverlay();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── close (with confirmation when dirty) ─────────────────────────────────

  bool get _isDirty {
    if (_invoice == null) return false;
    return _lines.any((l) => l.checked);
  }

  Future<void> _close() async {
    if (_isDirty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('إلغاء عملية الإرجاع'),
          content: const Text(
            'هل تريد إلغاء عملية الإرجاع؟ لن يتم حفظ أي تغييرات.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('لا، أكمل'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('نعم، إلغاء'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  // ── barcode capture ─────────────────────────────────────────────────────

  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (_searchFocus.hasFocus) return false;
    final pf = FocusManager.instance.primaryFocus;
    if (pf != null && pf is! FocusScopeNode && pf != _searchFocus) {
      return false;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final barcode = _barcodeBuffer.toString().trim();
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      if (barcode.isNotEmpty) {
        _searchInvoice(barcode);
        return true;
      }
      return false;
    }
    final char = event.character;
    if (char != null && char.isNotEmpty && !_isModifier(event.logicalKey)) {
      _barcodeBuffer.write(char);
      _barcodeTimer?.cancel();
      _barcodeTimer = Timer(const Duration(milliseconds: 200), () {
        _barcodeBuffer.clear();
      });
      return true;
    }
    return false;
  }

  bool _isModifier(LogicalKeyboardKey k) =>
      k == LogicalKeyboardKey.shift ||
      k == LogicalKeyboardKey.control ||
      k == LogicalKeyboardKey.alt ||
      k == LogicalKeyboardKey.meta;

  // ── live search (autocomplete) ────────────────────────────────────────────

  /// Heuristic: a hardware scanner dumps the whole code almost instantly.
  /// If the field jumped past a few characters within 100ms, treat it as a
  /// scan and skip the dropdown — the trailing Enter triggers a direct lookup.
  bool _isBarcodeScan(String value) {
    final now = DateTime.now();
    final delta = now.difference(_lastInputTime);
    _lastInputTime = now;
    return value.length > 5 && delta.inMilliseconds < 100;
  }

  void _onSearchChanged(String value) {
    final scan = _isBarcodeScan(value);
    setState(() {}); // refresh the clear (×) suffix icon

    if (scan) {
      // Scanner input — let the existing barcode/Enter flow handle it.
      _debounce?.cancel();
      _clearResults();
      return;
    }

    final q = value.trim();
    if (q.length < 2) {
      _debounce?.cancel();
      _clearResults();
      return;
    }

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _runLiveSearch(q);
    });
  }

  Future<void> _runLiveSearch(String query) async {
    setState(() {
      _liveSearching = true;
      _highlight = -1;
    });
    _showSuggestOverlay();

    final dao = ref.read(returnsDaoProvider);
    final results = await dao.searchInvoices(query, limit: _searchLimit);
    if (!mounted) return;

    // Ignore a stale response if the query changed while we were waiting.
    if (_searchCtrl.text.trim() != query) return;

    setState(() {
      _results = results;
      _liveSearching = false;
      _searchedOnce = true;
    });
    _showSuggestOverlay();
  }

  void _clearResults() {
    _results = const [];
    _liveSearching = false;
    _searchedOnce = false;
    _highlight = -1;
    _removeSuggestOverlay();
    if (mounted) setState(() {});
  }

  void _onClearSearch() {
    _searchCtrl.clear();
    _debounce?.cancel();
    _clearResults();
    setState(() {
      _invoice = null;
      _lines = const [];
      _error = null;
      _alreadyReturnedNote = '';
    });
    _searchFocus.requestFocus();
  }

  /// Load the invoice for a tapped/selected dropdown result — reuses the exact
  /// same lookup path as a barcode scan (by id).
  void _selectResult(InvoiceSearchResult r) {
    _searchCtrl.text = r.displayNumber.toString();
    _clearResults();
    _searchInvoice(r.id.toString());
  }

  // Arrow / Enter / Esc handling while the search field is focused.
  KeyEventResult _onSearchFieldKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final hasDropdown = _suggestOverlay != null && _results.isNotEmpty;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_suggestOverlay != null) {
        _clearResults();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (!hasDropdown) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlight = (_highlight + 1) % _results.length);
      _showSuggestOverlay();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(
        () => _highlight = (_highlight - 1 + _results.length) % _results.length,
      );
      _showSuggestOverlay();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      if (_highlight >= 0 && _highlight < _results.length) {
        _selectResult(_results[_highlight]);
        return KeyEventResult.handled;
      }
      // No highlighted row → fall through to the normal Enter lookup.
      return KeyEventResult.ignored;
    }
    return KeyEventResult.ignored;
  }

  // ── suggestion overlay ────────────────────────────────────────────────────

  void _showSuggestOverlay() {
    if (_searchCtrl.text.trim().length < 2) {
      _removeSuggestOverlay();
      return;
    }
    if (_suggestOverlay != null) {
      _suggestOverlay!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.of(context);
    _suggestOverlay = OverlayEntry(builder: (_) => _buildSuggestDropdown());
    overlay.insert(_suggestOverlay!);
  }

  void _removeSuggestOverlay() {
    _suggestOverlay?.remove();
    _suggestOverlay = null;
  }

  // ── invoice lookup ──────────────────────────────────────────────────────

  Future<void> _searchInvoice(String raw) async {
    final query = raw.trim();
    if (query.isEmpty) return;

    // A direct lookup supersedes the live-search dropdown.
    _debounce?.cancel();
    _results = const [];
    _removeSuggestOverlay();

    setState(() {
      _searching = true;
      _error = null;
    });

    final dao = ref.read(returnsDaoProvider);
    final id = int.tryParse(query);
    Invoice? inv;
    if (id != null) {
      inv = await dao.findInvoiceById(id) ?? await dao.findInvoiceByNumber(id);
    } else {
      inv = await dao.findInvoiceByBarcode(query);
    }
    if (inv == null) {
      setState(() {
        _searching = false;
        _invoice = null;
        _lines = const [];
        _error = 'الفاتورة غير موجودة. تأكد من رقم الفاتورة أو أعد المسح.';
      });
      return;
    }
    if (inv.returnStatus == 'fully_returned') {
      setState(() {
        _searching = false;
        _invoice = inv;
        _lines = const [];
        _error = 'هذه الفاتورة تم إرجاعها بالكامل مسبقاً.';
      });
      return;
    }

    final lines = await dao.linesFor(inv.id);
    final returned = await dao.alreadyReturnedFor(inv.id);
    final returnedMap = {for (final r in returned) r.invoiceLineId: r};

    final db = ref.read(databaseProvider);
    final products =
        await (db.select(db.products)..where(
              (p) => p.id.isIn(lines.map((l) => l.productId).toSet().toList()),
            ))
            .get();
    final productMap = {for (final p in products) p.id: p};

    final vms = <_LineVM>[];
    var anyPartial = false;
    for (final line in lines) {
      final r = returnedMap[line.id];
      final returnedUnits = r?.qtyUnits ?? 0;
      final returnedGrams = r?.qtyGrams ?? 0;
      if (returnedUnits > 0 || returnedGrams > 0) anyPartial = true;
      final isWeight = productMap[line.productId]?.type == 'weight';
      vms.add(
        _LineVM(
          line: line,
          returnableUnits: (line.qtyUnits - returnedUnits).clamp(
            0,
            line.qtyUnits,
          ),
          returnableGrams: (line.qtyGrams - returnedGrams).clamp(
            0,
            line.qtyGrams,
          ),
          isWeight: isWeight,
        ),
      );
    }

    setState(() {
      _searching = false;
      _invoice = inv;
      _lines = vms;
      _alreadyReturnedNote = anyPartial
          ? 'ملاحظة: هذه الفاتورة تم إرجاع جزء منها سابقاً.'
          : '';
    });
  }

  // ── selection handlers ─────────────────────────────────────────────────

  void _toggleLine(_LineVM vm, bool? value) {
    setState(() {
      vm.checked = value ?? false;
      if (vm.checked) {
        if (vm.isWeight) {
          vm.qtyGrams = vm.returnableGrams;
          vm.qtyUnits = 0;
        } else {
          vm.qtyUnits = vm.returnableUnits;
          vm.qtyGrams = 0;
        }
      } else {
        vm.qtyUnits = 0;
        vm.qtyGrams = 0;
      }
    });
  }

  void _changeQty(_LineVM vm, int delta) {
    setState(() {
      if (vm.isWeight) {
        vm.qtyGrams = (vm.qtyGrams + delta * 100).clamp(0, vm.returnableGrams);
      } else {
        vm.qtyUnits = (vm.qtyUnits + delta).clamp(0, vm.returnableUnits);
      }
    });
  }

  // ── derived ───────────────────────────────────────────────────────────

  List<_LineVM> get _selectedLines => _lines
      .where((l) => l.checked && (l.isWeight ? l.qtyGrams > 0 : l.qtyUnits > 0))
      .toList();

  int get _totalReturnValue =>
      _selectedLines.fold(0, (s, l) => s + l.lineValue);

  bool get _canConfirm =>
      _selectedLines.isNotEmpty && _selectedReason != null && !_submitting;

  // ── confirm ───────────────────────────────────────────────────────────

  Future<void> _confirm() async {
    final inv = _invoice;
    if (inv == null || !_canConfirm) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تأكيد الإرجاع'),
        content: Text(
          'سيتم إرجاع ${_selectedLines.length} منتج بقيمة إجمالية '
          '${MoneyUtils.formatInvoice(_totalReturnValue)} ج.م وإضافة الكميات '
          'إلى مخزون السوبر ماركت.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _submitting = true);

    final auth = ref.read(authProvider);
    final cashierId = auth.user?.id ?? inv.cashierId;
    final shiftId = ref.read(posProvider).activeShift?.id ?? inv.shiftId;

    final dao = ref.read(returnsDaoProvider);
    final items = _selectedLines
        .map(
          (vm) => ReturnLineInput(
            invoiceLineId: vm.line.id,
            productId: vm.line.productId,
            qtyUnits: vm.qtyUnits,
            qtyGrams: vm.qtyGrams,
            unitPricePiastres: vm.line.unitPrice,
            lineValuePiastres: vm.lineValue,
            isWeight: vm.isWeight,
          ),
        )
        .toList();

    try {
      final returnId = await dao.createReturn(
        invoiceId: inv.id,
        cashierId: cashierId,
        shiftId: shiftId,
        reason: _selectedReason!,
        items: items,
      );

      // Receipts show the name entered on the current shift.
      final shiftName = ref.read(posProvider).activeShift?.cashierName;
      await _printReturnReceipt(
        returnId,
        inv,
        (shiftName != null && shiftName.isNotEmpty)
            ? shiftName
            : auth.user?.name,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSuccess?.call('✓ تم تسجيل المرتجع وتحديث المخزن بنجاح');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'فشل تسجيل المرتجع: $e';
      });
    }
  }

  Future<void> _printReturnReceipt(
    int returnId,
    Invoice inv,
    String? cashierName,
  ) async {
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) return;

    final lines = <ReceiptLine>[];
    var newTotal = 0;
    for (final vm in _lines) {
      final selected = _selectedLines.any((s) => s.line.id == vm.line.id);
      if (!selected) {
        final remainingQty = vm.isWeight
            ? vm.returnableGrams
            : vm.returnableUnits;
        final remainingValue = remainingQty > 0
            ? (vm.isWeight
                  ? (remainingQty * vm.line.unitPrice) ~/ 1000
                  : remainingQty * vm.line.unitPrice)
            : 0;
        if (remainingQty > 0) {
          lines.add(
            ReceiptLine(
              name: vm.line.productName,
              qtyUnits: vm.isWeight ? 0 : remainingQty,
              qtyGrams: vm.isWeight ? remainingQty : 0,
              unitPrice: vm.line.unitPrice,
              lineTotal: remainingValue,
            ),
          );
          newTotal += remainingValue;
        }
      } else {
        final remaining = vm.isWeight
            ? vm.returnableGrams - vm.qtyGrams
            : vm.returnableUnits - vm.qtyUnits;
        if (remaining > 0) {
          final remainingValue = vm.isWeight
              ? (remaining * vm.line.unitPrice) ~/ 1000
              : remaining * vm.line.unitPrice;
          lines.add(
            ReceiptLine(
              name: vm.line.productName,
              qtyUnits: vm.isWeight ? 0 : remaining,
              qtyGrams: vm.isWeight ? remaining : 0,
              unitPrice: vm.line.unitPrice,
              lineTotal: remainingValue,
            ),
          );
          newTotal += remainingValue;
        }
      }
    }

    final returnedLines = _selectedLines
        .map(
          (vm) => ReceiptLine(
            name: vm.line.productName,
            qtyUnits: vm.qtyUnits,
            qtyGrams: vm.qtyGrams,
            unitPrice: vm.line.unitPrice,
            lineTotal: vm.lineValue,
          ),
        )
        .toList();

    final data = ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress.isNotEmpty
          ? settings.storeAddress
          : null,
      storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
      invoiceId: inv.id,
      invoiceNumber: inv.number,
      barcode: inv.barcode,
      lines: lines,
      subtotal: newTotal,
      discount: 0,
      total: newTotal,
      returnedLines: returnedLines,
      paymentMethod: 'cash',
      createdAt: inv.createdAt,
      cashierName: cashierName,
      isReturn: true,
      returnReason: _selectedReason,
    );

    final printer = ref.read(receiptPrinterProvider);
    await printer.printReceiptAsImage(context, printerName, data);
  }

  // ── build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dialogWidth = size.width - 96 < 900 ? size.width - 96 : 900.0;
    final dialogHeight = size.height - 64 < 700 ? size.height - 64 : 700.0;

    // Always intercept and route through `_close()` — it shows the
    // confirmation when needed, or pops immediately when nothing's been
    // touched yet. Keeps barrier-tap and X-button behavior identical.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _close();
      },
      child: Dialog(
        backgroundColor: VelocityColors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: dialogWidth,
          height: dialogHeight,
          child: Column(
            children: [
              _buildHeader(),
              _buildFixedSection(),
              Expanded(child: _buildScrollable()),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: VelocityColors.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _submitting ? null : _close,
            icon: const Icon(Icons.close),
            tooltip: 'إغلاق',
          ),
          const SizedBox(width: 4),
          const Text(
            'إرجاع منتجات — مرتجع',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: CompositedTransformTarget(
                  link: _searchLink,
                  child: TextField(
                    controller: _searchCtrl,
                    focusNode: _searchFocus,
                    decoration: InputDecoration(
                      hintText: 'امسح باركود الفاتورة أو أدخل رقمها...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              tooltip: 'مسح',
                              onPressed: _onClearSearch,
                            )
                          : null,
                      filled: true,
                      fillColor: VelocityColors.surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.text,
                    onChanged: _onSearchChanged,
                    onSubmitted: _searchInvoice,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _searching
                      ? null
                      : () => _searchInvoice(_searchCtrl.text),
                  icon: _searching
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.search),
                  label: const Text('بحث'),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: VelocityColors.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: VelocityColors.error),
              ),
            ),
          ],
          if (_alreadyReturnedNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _alreadyReturnedNote,
              style: TextStyle(fontSize: 12, color: VelocityColors.warning),
            ),
          ],
          if (_invoice != null) ...[
            const SizedBox(height: 10),
            _buildInvoiceHeader(_invoice!),
          ],
        ],
      ),
    );
  }

  // ── suggestion dropdown UI ────────────────────────────────────────────────

  Widget _buildSuggestDropdown() {
    final width = _searchLink.leaderSize?.width ?? 360.0;
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _searchLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        offset: const Offset(0, 6),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: Container(
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: VelocityColors.outlineVariant),
                ),
                child: _suggestContent(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _suggestContent() {
    final q = _searchCtrl.text.trim();

    if (_liveSearching && _results.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text(
              'جاري البحث...',
              style: TextStyle(color: VelocityColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    if (_searchedOnce && _results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'لا توجد فواتير مطابقة لـ «$q»',
          style: TextStyle(color: VelocityColors.onSurfaceVariant),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: _results.length,
            separatorBuilder: (_, __) =>
                Divider(height: 1, color: VelocityColors.outlineVariant),
            itemBuilder: (_, i) => _buildSuggestRow(_results[i], i),
          ),
        ),
        if (_results.length >= _searchLimit)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: VelocityColors.surfaceContainerLow,
              border: Border(
                top: BorderSide(color: VelocityColors.outlineVariant),
              ),
            ),
            child: Text(
              'اكتب المزيد لتضييق نتائج البحث',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSuggestRow(InvoiceSearchResult r, int index) {
    final highlighted = index == _highlight;
    return Material(
      color: highlighted
          ? VelocityColors.surfaceContainerHigh
          : VelocityColors.surfaceContainerLowest,
      child: InkWell(
        onTap: () => _selectResult(r),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 16,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'فاتورة #${r.displayNumber}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _returnStatusBadge(r.returnStatus),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                _fmtDateTime(r.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${r.lineCount} ${r.lineCount == 1 ? 'صنف' : 'أصناف'}'
                '  |  ${MoneyUtils.formatInvoice(r.totalPiastres)} ج.م'
                '  |  ${_paymentLabel(r.paymentMethod)}',
                style: TextStyle(
                  fontSize: 12,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
              if (r.cashierName.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'الكاشير: ${r.cashierName}',
                  style: TextStyle(
                    fontSize: 11,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _returnStatusBadge(String status) {
    if (status == 'partial') {
      return _badge(
        'مرتجع جزئي',
        VelocityColors.warningContainer,
        VelocityColors.onWarningContainer,
      );
    }
    if (status == 'fully_returned') {
      return _badge(
        'مرتجع بالكامل',
        VelocityColors.errorContainer,
        VelocityColors.error,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _badge(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
    ),
  );

  String _fmtDateTime(DateTime dt) {
    final h24 = dt.hour;
    final ampm = h24 < 12 ? 'ص' : 'م';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$d/$mo/${dt.year} — ${h12.toString().padLeft(2, '0')}:$mi $ampm';
  }

  String _paymentLabel(String method) {
    switch (method) {
      case 'cash':
        return 'نقدي';
      case 'card':
        return 'بطاقة';
      default:
        return method.isEmpty ? '—' : method;
    }
  }

  Widget _buildScrollable() {
    if (_invoice == null) {
      return const Center(child: Text('قم بمسح فاتورة لعرض بنودها'));
    }
    if (_lines.isEmpty) {
      return const Center(child: Text('لا توجد بنود قابلة للإرجاع'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _lines.length,
      itemBuilder: (_, i) => _buildLineRow(_lines[i]),
    );
  }

  Widget _buildInvoiceHeader(Invoice inv) {
    final dt = inv.createdAt;
    final dateStr =
        '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}'
        '  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فاتورة رقم: ${inv.number > 0 ? inv.number : inv.id}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الإجمالي: ${MoneyUtils.formatInvoice(inv.total)} ج.م',
                  style: TextStyle(
                    fontSize: 14,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  '$dateStr',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (inv.returnStatus == 'partial')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: VelocityColors.warningContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'مرتجع جزئي',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onWarningContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLineRow(_LineVM vm) {
    final disabled = vm.isFullyReturned;
    final orig = vm.isWeight
        ? '${(vm.line.qtyGrams / 1000).toStringAsFixed(3)} كجم'
        : '${vm.line.qtyUnits} قطعة';
    final rem = vm.isWeight
        ? '${(vm.returnableGrams / 1000).toStringAsFixed(3)} كجم'
        : '${vm.returnableUnits} قطعة';

    return Opacity(
      opacity: disabled ? 0.4 : 1.0,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VelocityColors.outlineVariant),
        ),
        child: Row(
          children: [
            Checkbox(
              value: vm.checked,
              onChanged: disabled ? null : (v) => _toggleLine(vm, v),
            ),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vm.line.productName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'الأصلية: $orig  •  المتاح للإرجاع: $rem',
                    style: TextStyle(
                      fontSize: 11,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: vm.checked && !disabled
                  ? _buildQtyStepper(vm)
                  : const SizedBox.shrink(),
            ),
            SizedBox(
              width: 90,
              child: Text(
                vm.checked && !disabled
                    ? '${MoneyUtils.formatInvoice(vm.lineValue)} ج.م'
                    : '—',
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQtyStepper(_LineVM vm) {
    final display = vm.isWeight
        ? '${(vm.qtyGrams / 1000).toStringAsFixed(3)} كجم'
        : '${vm.qtyUnits}';
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: () => _changeQty(vm, -1),
          icon: const Icon(Icons.remove_circle_outline),
          iconSize: 22,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        SizedBox(
          width: 70,
          child: Text(
            display,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: () => _changeQty(vm, 1),
          icon: const Icon(Icons.add_circle_outline),
          iconSize: 22,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    if (_invoice == null || _lines.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: VelocityColors.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _submitting ? null : _close,
                child: const Text('إلغاء العملية'),
              ),
            ),
          ],
        ),
      );
    }

    final selectedCount = _selectedLines.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLow,
        border: Border(top: BorderSide(color: VelocityColors.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المنتجات المُرجَعة: $selectedCount',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                'إجمالي قيمة المرتجع: ${MoneyUtils.formatInvoice(_totalReturnValue)} ج.م',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: VelocityColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedReason,
            dropdownColor: VelocityColors.surfaceContainerLowest,
            style: TextStyle(color: VelocityColors.onSurface),
            decoration: InputDecoration(
              labelText: 'سبب الإرجاع',
              filled: true,
              fillColor: VelocityColors.surfaceContainerLowest,
              isDense: true,
            ),
            items: _reasonOptions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _selectedReason = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : _close,
                  child: const Text('إلغاء العملية'),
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
                  label: Text(
                    _submitting
                        ? 'جاري التأكيد...'
                        : 'تأكيد الإرجاع وتحديث المخزن',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
