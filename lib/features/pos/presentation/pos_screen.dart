import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/services.dart';

import 'package:drift/drift.dart' hide Column, Table;
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/core/theme/pos_palette.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/core/widgets/store_logo_image.dart';
import 'package:pos_supermarket/features/pos/presentation/pos_theme_provider.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/data/services/shift_recovery_service.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';
import 'package:pos_supermarket/features/auth/widgets/admin_pin_dialog.dart';
import 'package:pos_supermarket/features/pos/widgets/shift_recovery_banner.dart';
import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';
import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/pos/dialogs/goods_receiving_dialog.dart';
import 'package:pos_supermarket/features/pos/dialogs/return_dialog.dart';
import 'package:pos_supermarket/features/pos/dialogs/smart_scan_transfer_dialog.dart';
import 'package:pos_supermarket/core/utils/scale_barcode_parser.dart';
import 'package:pos_supermarket/data/db/daos/product_dao.dart';
import 'package:pos_supermarket/features/pos/presentation/held_orders_provider.dart';
import 'package:pos_supermarket/features/pos/widgets/pos_weight_grid.dart';
import 'package:pos_supermarket/features/pos/widgets/weight_products_panel.dart';
import 'package:pos_supermarket/features/products/presentation/add_product_screen.dart';

import 'pos_notifier.dart';

/// Live list of active products for the POS search. The Autocomplete filters
/// this in memory (synchronously) — an async `optionsBuilder` can desync and
/// hand `onSelected` the wrong product, so we avoid it entirely.
final _posSearchProductsProvider = StreamProvider.autoDispose<List<Product>>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return (db.select(
    db.products,
  )..where((p) => p.isActive.equals(true))).watch();
});

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

String _arabicDate(DateTime date) {
  const months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

// ─────────────────────────────────────────────────────────────────────────────
// _PulsingDot — animated status indicator
// ─────────────────────────────────────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  final Color color;
  final bool animate;

  const _PulsingDot({required this.color, this.animate = true});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _opacity = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
    if (widget.animate) _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (_, __) => Opacity(
        opacity: widget.animate ? _opacity.value : 1.0,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ShiftElapsedText — self-ticking HH:MM:SS counter
// Derives elapsed from (now - openedAt) on each tick; never stores duration
// in external state. Rebuild scope is limited to this widget only.
// ─────────────────────────────────────────────────────────────────────────────

class _ShiftElapsedText extends StatefulWidget {
  final DateTime openedAt;

  const _ShiftElapsedText({required this.openedAt});

  @override
  State<_ShiftElapsedText> createState() => _ShiftElapsedTextState();
}

class _ShiftElapsedTextState extends State<_ShiftElapsedText> {
  late Timer _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.openedAt);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsed = DateTime.now().difference(widget.openedAt));
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _format(Duration d) {
    if (d.inHours >= 24) {
      final days = d.inDays;
      final h = (d.inHours % 24).toString().padLeft(2, '0');
      final m = (d.inMinutes % 60).toString().padLeft(2, '0');
      final s = (d.inSeconds % 60).toString().padLeft(2, '0');
      return '$days:$h:$m:$s';
    }
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _format(_elapsed),
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: VelocityColors.onSurface,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ShiftStatusChip — rounded pill showing shift info + tap actions menu
// ─────────────────────────────────────────────────────────────────────────────

class _ShiftStatusChip extends StatelessWidget {
  final Shift shift;
  final VoidCallback onLockSession;
  final VoidCallback onCloseShift;

  const _ShiftStatusChip({
    required this.shift,
    required this.onLockSession,
    required this.onCloseShift,
  });

  Future<void> _showActions(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;
    final screenWidth = MediaQuery.of(context).size.width;

    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + size.height + 6,
        screenWidth - (offset.dx + size.width),
        0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 8,
      items: [
        // TODO: إيقاف مؤقت للوردية — no pauseShift use case exists in PosNotifier.
        PopupMenuItem<String>(
          value: 'close',
          child: Row(
            children: const [
              Icon(
                Icons.stop_circle_outlined,
                size: 18,
                color: Color(0xFFEF4444),
              ),
              SizedBox(width: 12),
              Text(
                'إنهاء الوردية',
                style: TextStyle(fontSize: 14, color: Color(0xFFEF4444)),
              ),
            ],
          ),
        ),
      ],
    );

    if (result == 'close') onCloseShift();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showActions(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VelocityColors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _PulsingDot(color: Color(0xFF16A34A)),
            const SizedBox(width: 8),
            Text(
              'وردية #${shift.shiftNumber ?? 1}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: VelocityColors.onSurface,
              ),
            ),
            if (shift.cashierName.isNotEmpty) ...[
              Container(
                width: 1,
                height: 16,
                color: VelocityColors.outlineVariant,
                margin: const EdgeInsets.symmetric(horizontal: 10),
              ),
              Text(
                shift.cashierName,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ],
            Container(
              width: 1,
              height: 16,
              color: VelocityColors.outlineVariant,
              margin: const EdgeInsets.symmetric(horizontal: 10),
            ),
            _ShiftElapsedText(openedAt: shift.openedAt),
            const SizedBox(width: 8),
            Text(
              _arabicDate(shift.openedAt),
              style: TextStyle(
                fontSize: 11,
                color: VelocityColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.expand_more,
              size: 16,
              color: VelocityColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _NoShiftButton — shown in AppBar when no active shift
// ─────────────────────────────────────────────────────────────────────────────

class _NoShiftButton extends StatelessWidget {
  final VoidCallback onTap;

  const _NoShiftButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(
          Icons.add_circle_outline,
          size: 16,
          color: Color(0xFF16A34A),
        ),
        label: const Text(
          'فتح وردية جديدة',
          style: TextStyle(
            color: Color(0xFF16A34A),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF16A34A)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          backgroundColor: const Color(0xFFF0FDF4),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PrinterControl — merged printer button (settings + live status dot) shown at
// the far right of the app bar. Tap → printer-selection sheet. The status dot
// (green/red) reflects printerStatusProvider, polled every 15s.
// ─────────────────────────────────────────────────────────────────────────────

class _PrinterControl extends ConsumerWidget {
  final VoidCallback onTap;
  const _PrinterControl({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(printerStatusProvider);
    final connected = statusAsync.maybeWhen(
      data: (v) => v,
      orElse: () => false,
    );
    final color = connected ? const Color(0xFF22C55E) : const Color(0xFFEF4444);

    return Tooltip(
      message: 'الطابعة — إعدادات وحالة الاتصال',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.print, size: 18, color: Colors.white70),
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _AppBarAction — labeled icon button used in the POS app bar. Shows the icon
// with its name beside it, and an optional red count badge.
// ─────────────────────────────────────────────────────────────────────────────

class _AppBarAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final int badge;

  const _AppBarAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    final button = TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white70,
        disabledForegroundColor: Colors.white24,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
    if (badge <= 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          right: 2,
          top: 2,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
            constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
            child: Text(
              '$badge',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: VelocityColors.surfaceContainerLowest,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PosAppBar
// ─────────────────────────────────────────────────────────────────────────────

class _PosAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final VoidCallback onLockSession;
  final VoidCallback onCloseShift;
  final VoidCallback onOpenShift;
  final VoidCallback onGoodsReceipt;
  final VoidCallback onOpenReturn;
  final VoidCallback onOpenHeld;
  final VoidCallback onOpenShiftOrders;
  final VoidCallback onOpenAdmin;

  const _PosAppBar({
    required this.onLockSession,
    required this.onCloseShift,
    required this.onOpenShift,
    required this.onGoodsReceipt,
    required this.onOpenReturn,
    required this.onOpenHeld,
    required this.onOpenShiftOrders,
    required this.onOpenAdmin,
  });

  Future<void> _showPrinterSheet(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final printers = await ref.read(availablePrintersProvider.future);

    if (!context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'اختيار طابعة الفواتير',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  ...printers.map(
                    (p) => RadioListTile<String>(
                      title: Text(p),
                      value: p,
                      groupValue: settings.printerPort,
                      onChanged: (v) {
                        ref
                            .read(settingsProvider.notifier)
                            .update('printer_port', v ?? '');
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  if (printers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'لا توجد طابعات متاحة',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        ref.invalidate(availablePrintersProvider);
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('تحديث قائمة الطابعات'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posState = ref.watch(posProvider);
    final activeShift = posState.activeShift;
    final isDark = ref.watch(posDarkModeProvider);

    return Container(
      height: 64,
      color: const Color(0xFF1A2035),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── أقصى اليسار: استلام البضائع ──
            _AppBarAction(
              icon: Icons.move_to_inbox_outlined,
              label: 'استلام البضائع',
              onPressed: onGoodsReceipt,
            ),
            _AppBarAction(
              icon: Icons.assignment_return_outlined,
              label: 'مرتجع',
              onPressed: activeShift == null ? null : onOpenReturn,
            ),
            _AppBarAction(
              icon: Icons.receipt_long_outlined,
              label: 'طلبات الوردية',
              onPressed: activeShift == null ? null : onOpenShiftOrders,
            ),
            _AppBarAction(
              icon: Icons.pause_circle_outline,
              label: 'الطلبات المعلقة',
              onPressed: onOpenHeld,
              badge: ref.watch(heldOrdersProvider).length,
            ),

            const Spacer(),

            // ── تبديل الوضع الليلي/النهاري لشاشة الكاشير ──
            IconButton(
              onPressed: () => ref.read(posDarkModeProvider.notifier).toggle(),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: Colors.white70,
                size: 22,
              ),
              tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
              style: IconButton.styleFrom(padding: const EdgeInsets.all(8)),
            ),
            const SizedBox(width: 4),

            // ── أيقونة لوحة الإدارة (بوابة PIN) ──
            IconButton(
              onPressed: onOpenAdmin,
              icon: const Icon(
                Icons.admin_panel_settings_outlined,
                color: Colors.white70,
                size: 22,
              ),
              tooltip: 'لوحة الإدارة',
              style: IconButton.styleFrom(padding: const EdgeInsets.all(8)),
            ),
            const SizedBox(width: 4),

            // ── شيب الوردية ──
            if (activeShift != null)
              _ShiftStatusChip(
                shift: activeShift,
                onLockSession: onLockSession,
                onCloseShift: onCloseShift,
              )
            else
              _NoShiftButton(onTap: onOpenShift),

            // ── أقصى اليمين: الطابعة (إعدادات + حالة) ──
            const SizedBox(width: 8),
            _PrinterControl(onTap: () => _showPrinterSheet(context, ref)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Screen
// ─────────────────────────────────────────────────────────────────────────────

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _floatCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  bool _showShiftDialog = false;
  bool _reloadingShift = false;
  bool _namePrefilled = false;

  /// Set when the previous shift was auto-closed (crash/forced exit) and is
  /// still resumable. While non-null, the POS shows the recovery banner.
  Shift? _recoverableShift;

  late String _invoiceNumber;
  late String _invoiceDate;

  /// Width fraction (0–1) of the invoice panel within the main split. Adjusted
  /// by dragging the divider and persisted so it survives restarts.
  double _invoiceFraction = 0.40;
  static const double _minInvoiceFraction = 0.25;
  static const double _maxInvoiceFraction = 0.60;

  /// View preferences for the products panel — persisted like the fraction.
  bool _productsCollapsed = false; // hide the whole products panel
  bool _showWeight = true; // show the "منتجات بالوزن" category
  bool _showOther = true; // show the "منتجات أخرى" category

  // ── Global barcode capture (scanner works even without field focus) ──
  FocusNode? _searchFocusNode;
  TextEditingController? _searchController;
  final _barcodeBuffer = StringBuffer();
  Timer? _barcodeTimer;

  // ── Manual product-search dropdown ──
  final LayerLink _searchLink = LayerLink();
  OverlayEntry? _searchOverlay;
  List<Product> _searchResults = const [];
  int _searchHighlight = -1;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode(onKeyEvent: _onSearchFieldKey);
    _generateInvoice();
    _loadInvoiceFraction();
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  Future<void> _loadInvoiceFraction() async {
    try {
      final db = ref.read(databaseProvider);
      final rows = await db.select(db.appSettings).get();
      final map = {for (final s in rows) s.key: s.value};
      final v = double.tryParse(map['pos_invoice_fraction'] ?? '');
      if (!mounted) return;
      setState(() {
        if (v != null) {
          _invoiceFraction = v.clamp(_minInvoiceFraction, _maxInvoiceFraction);
        }
        _productsCollapsed = map['pos_products_collapsed'] == 'true';
        _showWeight = (map['pos_show_weight'] ?? 'true') == 'true';
        _showOther = (map['pos_show_other'] ?? 'true') == 'true';
      });
    } catch (_) {}
  }

  Future<void> _savePref(String key, String value) async {
    try {
      final db = ref.read(databaseProvider);
      final existing = await (db.select(
        db.appSettings,
      )..where((s) => s.key.equals(key))).getSingleOrNull();
      if (existing == null) {
        await db
            .into(db.appSettings)
            .insert(AppSettingsCompanion.insert(key: key, value: value));
      } else {
        await (db.update(db.appSettings)..where((s) => s.key.equals(key)))
            .write(AppSettingsCompanion(value: Value(value)));
      }
    } catch (_) {}
  }

  Future<void> _saveInvoiceFraction() async {
    try {
      final db = ref.read(databaseProvider);
      final value = _invoiceFraction.toStringAsFixed(3);
      final existing = await (db.select(
        db.appSettings,
      )..where((s) => s.key.equals('pos_invoice_fraction'))).getSingleOrNull();
      if (existing == null) {
        await db
            .into(db.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'pos_invoice_fraction',
                value: value,
              ),
            );
      } else {
        await (db.update(db.appSettings)
              ..where((s) => s.key.equals('pos_invoice_fraction')))
            .write(AppSettingsCompanion(value: Value(value)));
      }
    } catch (_) {}
  }

  void _setProductsCollapsed(bool v) {
    setState(() => _productsCollapsed = v);
    _savePref('pos_products_collapsed', v ? 'true' : 'false');
  }

  void _setShowWeight(bool v) {
    setState(() => _showWeight = v);
    _savePref('pos_show_weight', v ? 'true' : 'false');
  }

  void _setShowOther(bool v) {
    setState(() => _showOther = v);
    _savePref('pos_show_other', v ? 'true' : 'false');
  }

  void _generateInvoice() {
    final now = DateTime.now();
    final seq = ((now.millisecondsSinceEpoch ~/ 1000) % 10000)
        .toString()
        .padLeft(4, '0');
    _invoiceNumber = '#${now.year.toString().substring(2)}-$seq';
    _invoiceDate = _arabicDate(now);
  }

  Future<void> _checkShift() async {
    final auth = ref.read(authProvider);
    final userId = auth.user?.id;
    if (userId == null) {
      _reloadingShift = false;
      return;
    }

    final recovery = ref.read(shiftRecoveryServiceProvider);
    // A shift left 'open' at startup means the app didn't close it cleanly
    // (crash/forced exit). Auto-close it and print its Z-report (best effort).
    final orphan = await recovery.autoCloseOrphanOpenShift();
    if (orphan != null) {
      await _printAutoCloseZReport(orphan);
    }
    // If an auto-closed shift is still resumable, prompt the cashier.
    final resumable = await recovery.getResumableShift();
    if (resumable != null) {
      _reloadingShift = false;
      if (!mounted) return;
      setState(() => _recoverableShift = resumable);
      return;
    }

    final error = await ref.read(posProvider.notifier).loadActiveShift(userId);
    _reloadingShift = false;
    if (!mounted) return;

    if (error != null) {
      setState(() => _showShiftDialog = true);
    }
    // No local timer — _ShiftElapsedText owns its own Timer.
  }

  /// Best-effort Z-report for a shift that was just auto-closed on startup.
  Future<void> _printAutoCloseZReport(Shift shift) async {
    try {
      final db = ref.read(databaseProvider);
      final invoices = await (db.select(
        db.invoices,
      )..where((i) => i.shiftId.equals(shift.id))).get();
      final drawerReceipts =
          await (db.select(db.goodsReceipts)..where(
                (r) =>
                    r.fromDrawer.equals(true) &
                    r.createdAt.isBiggerThanValue(shift.openedAt),
              ))
              .get();
      final drawer = drawerReceipts.fold<int>(0, (s, r) => s + r.totalCost);
      await _printShiftReport(shift, invoices, drawer, shift.expectedCash ?? 0);
    } catch (_) {
      // Printer unavailable at startup — never block the recovery flow.
    }
  }

  /// Cashier chose to open a new shift → lock the old one from being resumed.
  Future<void> _startNewAfterRecovery() async {
    final shift = _recoverableShift;
    if (shift != null) {
      await ref.read(shiftRecoveryServiceProvider).markUnresumable(shift.id);
    }
    if (!mounted) return;
    setState(() {
      _recoverableShift = null;
      _showShiftDialog = true;
    });
  }

  /// Cashier requested resume → verify admin PIN, then reopen the shift.
  Future<void> _requestResumeFromBanner() async {
    final shift = _recoverableShift;
    if (shift == null) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const AdminPinDialog(purpose: 'استكمال الوردية المغلقة تلقائياً'),
    );
    if (ok != true || !mounted) return;
    await _resumeShift(shift.id);
  }

  Future<void> _resumeShift(int shiftId) async {
    await ref.read(shiftRecoveryServiceProvider).resumeShift(shiftId);
    // The admin only authorized the action — keep the running session as cashier.
    await ref.read(authProvider.notifier).demoteToCashier();
    final userId = ref.read(authProvider).user?.id ?? 1;
    await ref.read(posProvider.notifier).loadActiveShift(userId);
    if (!mounted) return;
    setState(() {
      _recoverableShift = null;
      _showShiftDialog = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✓ تم استكمال الوردية'),
        backgroundColor: Color(0xFF16A34A),
      ),
    );
  }

  /// Pre-fill the cashier name from the last opened shift (saved in settings),
  /// so a returning cashier just confirms.
  Future<void> _prefillCashierName() async {
    if (_namePrefilled) return;
    _namePrefilled = true;
    try {
      final db = ref.read(databaseProvider);
      final row = await (db.select(
        db.appSettings,
      )..where((s) => s.key.equals('last_cashier_name'))).getSingleOrNull();
      final last = row?.value ?? '';
      if (last.isNotEmpty && _nameCtrl.text.isEmpty && mounted) {
        _nameCtrl.text = last;
        setState(() {});
      }
    } catch (_) {}
  }

  bool get _cashierNameValid => _nameCtrl.text.trim().length >= 2;

  Future<void> _doOpenShift() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الاسم يجب أن يكون حرفين على الأقل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final auth = ref.read(authProvider);
    final userId = auth.user?.id ?? 1;
    final float = (int.tryParse(_floatCtrl.text) ?? 0) * 100;
    final error = await ref
        .read(posProvider.notifier)
        .openShift(userId, openingFloat: float, cashierName: name);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    } else if (mounted) {
      // Remember the name for next time.
      await ref
          .read(settingsProvider.notifier)
          .update('last_cashier_name', name);
      _namePrefilled = false;
      if (mounted) setState(() => _showShiftDialog = false);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _barcodeTimer?.cancel();
    _removeSearchOverlay();
    _searchController?.dispose();
    _searchFocusNode?.dispose();
    _floatCtrl.dispose();
    _nameCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  // ── Hardware keyboard handler: captures barcode scanner input globally ──
  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;

    // If our search field already has focus, let it handle keys normally
    if (_searchFocusNode?.hasFocus == true) return false;

    // If any OTHER specific widget has focus (e.g. a TextField in a dialog or
    // the goods-receipt screen), don't intercept — let it receive the input
    final pf = FocusManager.instance.primaryFocus;
    if (pf != null && pf is! FocusScopeNode && pf != _searchFocusNode) {
      return false;
    }

    // F8 → Suspend (hold) the current order
    if (event.logicalKey == LogicalKeyboardKey.f8) {
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      _suspendOrder();
      return true;
    }

    // F9 → Weight products panel (only when a shift is open)
    if (event.logicalKey == LogicalKeyboardKey.f9) {
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      _openWeightPanel();
      return true;
    }

    // F10 → Return dialog (only when a shift is open)
    if (event.logicalKey == LogicalKeyboardKey.f10) {
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      _openReturnDialog();
      return true;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter) {
      final barcode = _barcodeBuffer.toString().trim();
      _barcodeBuffer.clear();
      _barcodeTimer?.cancel();
      if (barcode.isNotEmpty) {
        _handleGlobalBarcodeScan(barcode);
        return true;
      }
      return false;
    }

    final char = event.character;
    if (char != null && char.isNotEmpty && !_isModifierKey(event.logicalKey)) {
      _barcodeBuffer.write(char);
      _barcodeTimer?.cancel();
      // Clear buffer if no new char arrives within 200ms (not a scanner)
      _barcodeTimer = Timer(const Duration(milliseconds: 200), () {
        _barcodeBuffer.clear();
      });
      return true;
    }

    return false;
  }

  bool _isModifierKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.shift ||
        key == LogicalKeyboardKey.control ||
        key == LogicalKeyboardKey.alt ||
        key == LogicalKeyboardKey.meta;
  }

  Future<void> _handleGlobalBarcodeScan(String barcode) async {
    final db = ref.read(databaseProvider);
    final dao = ProductDao(db);

    // ── Scale barcode? (prefix '2', 13 digits, valid EAN-13 check digit) ──────
    final scaleResult = ScaleBarcodeParser.tryParse(barcode);
    if (scaleResult != null) {
      final product = await dao.getByScaleCode(scaleResult.scaleCode);
      if (!mounted) return;
      if (product == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'لا يوجد منتج مسجل بكود الميزان: ${ScaleBarcodeParser.displayCode(scaleResult.scaleCode)}.\n'
              'تأكد من إضافة المنتج في شاشة المنتجات بنفس الكود.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }
      // Weight product found — add to cart with the grams decoded from the
      // barcode; price is computed from our stored price-per-kg (not from
      // the barcode, which encodes weight only, not price).
      await _addWeightProductToCart(product, scaleResult.weightGrams);
      return;
    }

    // ── Normal SKU / GTIN lookup ─────────────────────────────────────────────
    final exact =
        await (db.select(db.products)
              ..where((p) => p.sku.equals(barcode))
              ..limit(1))
            .get();

    if (!mounted) return;

    if (exact.isNotEmpty) {
      await _addToCart(exact.first);
    } else {
      await _promptRegisterUnknownProduct(barcode);
    }
  }

  /// Unregistered-barcode flow: ask whether to register the product now. On
  /// "نعم" open the add-product dialog pre-filled with [barcode]; once the
  /// product is saved (found in the DB afterwards), add it to the cart.
  Future<void> _promptRegisterUnknownProduct(String barcode) async {
    final confirmed = await showUnregisteredProductDialog(context, barcode);
    if (confirmed != true || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 640,
          height: MediaQuery.of(context).size.height * 0.9,
          child: AddProductScreen(initialBarcode: barcode),
        ),
      ),
    );
    if (!mounted) return;

    // The add screen closes on success; look the product up by its barcode and
    // add it straight to the invoice (the cashier just created it, so skip the
    // stock-warning prompts — checkout still reconciles the balances). If the
    // cashier cancelled the add screen, nothing is found and nothing is added.
    final db = ref.read(databaseProvider);
    final created =
        await (db.select(db.products)
              ..where((p) => p.sku.equals(barcode))
              ..limit(1))
            .get();
    if (created.isNotEmpty && mounted) {
      ref.read(posProvider.notifier).addItem(created.first);
    }
    _resetSearchField();
  }

  /// Adds a weight product to the cart with a pre-determined weight in grams
  /// (decoded from the scale barcode). Respects the same stock / expiry checks
  /// as the manual weight-entry flow, except untracked weight products bypass
  /// all availability checks.
  Future<void> _addWeightProductToCart(Product product, int grams) async {
    // Expiry guard (applies to tracked products only — untracked have no stock).
    if (product.tracksInventory) {
      final expiry = product.expiryDate;
      if (expiry != null && expiry.isBefore(TimeUtils.egyptNow())) {
        if (!mounted) return;
        await showExpiredProductDialog(context, product.nameAr);
        return;
      }
    }

    // Untracked: no stock to check — always add at the scanned weight.
    if (!product.tracksInventory) {
      ref.read(posProvider.notifier).addWeightItem(product, grams);
      return;
    }

    if (!mounted) return;

    // Check supermarket stock (grams).
    final stockDao = ref.read(stockDaoProvider);
    final smBal = await stockDao.getBalance(
      product.id,
      AppConstants.supermarketLocation,
    );
    final srBal = await stockDao.getBalance(
      product.id,
      AppConstants.stockroomLocation,
    );
    final smGrams = smBal?.quantityGrams ?? 0;

    // Subtract what's already in the cart for this product.
    final cartGrams = ref
        .read(posProvider)
        .items
        .where((i) => i.product.id == product.id)
        .fold<int>(0, (s, i) => s + i.qtyGrams);

    final availableGrams = (smGrams - cartGrams).clamp(0, smGrams);

    if (!mounted) return;

    if (availableGrams <= 0) {
      final srGrams = srBal?.quantityGrams ?? 0;
      if (srGrams > 0) {
        await showDialog(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('نفد المخزون في الماركت'),
              content: Text(
                'المنتج "${product.nameAr}" نفد في المعرض.\n'
                'يوجد ${(srGrams / 1000).toStringAsFixed(3)} كجم في المخزن.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('حسناً'),
                ),
              ],
            ),
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('المنتج "${product.nameAr}" نفد تماماً'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final clampedGrams = grams.clamp(0, availableGrams);
    ref.read(posProvider.notifier).addWeightItem(product, clampedGrams);
  }

  /// Scan-flow decision tree (re-runs on EVERY scan):
  ///   expired? → block
  ///   available = supermarketBalance − qtyAlreadyInCart
  ///   available > 0? → add to cart normally
  ///   stockroom > 0? → SmartScanTransferDialog (with qty selector)
  ///   else → "نفد تماماً" dialog
  Future<void> _addToCart(Product product) async {
    // 1) Expiry guard
    final expiry = product.expiryDate;
    if (expiry != null && expiry.isBefore(TimeUtils.egyptNow())) {
      await showExpiredProductDialog(context, product.nameAr);
      _resetSearchField();
      return;
    }

    // 2) Look up balances at both locations
    final stockDao = ref.read(stockDaoProvider);
    final smBal = await stockDao.getBalance(
      product.id,
      AppConstants.supermarketLocation,
    );
    final srBal = await stockDao.getBalance(
      product.id,
      AppConstants.stockroomLocation,
    );

    final isWeight = product.type == 'weight';
    final smUnits = smBal?.quantityUnits ?? 0;
    final smGrams = smBal?.quantityGrams ?? 0;
    final srUnits = srBal?.quantityUnits ?? 0;
    final srGrams = srBal?.quantityGrams ?? 0;

    // 3) Subtract what's already in the active cart for this product.
    final cartItems = ref
        .read(posProvider)
        .items
        .where((i) => i.product.id == product.id);
    final cartUnits = cartItems.fold<int>(0, (s, i) => s + i.qtyUnits);
    final cartGrams = cartItems.fold<int>(0, (s, i) => s + i.qtyGrams);

    final availableUnits = (smUnits - cartUnits).clamp(0, smUnits);
    final availableGrams = (smGrams - cartGrams).clamp(0, smGrams);
    final hasAvailable = isWeight ? availableGrams > 0 : availableUnits > 0;
    final hasStockroom = isWeight ? srGrams > 0 : srUnits > 0;

    // 4) Normal path — shelf has capacity beyond what's in the cart
    if (hasAvailable) {
      ref.read(posProvider.notifier).addItem(product);
      _resetSearchField();
      return;
    }

    if (!mounted) return;

    // 4.5) Stock warnings disabled — add silently, no dialog. Checkout will
    // pull the shortfall from the stockroom (or let the balance go negative
    // if both locations are empty).
    final warningsEnabled = ref.read(settingsProvider).stockWarningsEnabled;
    if (!warningsEnabled) {
      ref.read(posProvider.notifier).addItem(product);
      _resetSearchField();
      return;
    }

    // 5) Stockroom rescue path — supermarket exhausted but stockroom has more
    if (hasStockroom) {
      // Decide the reason copy: did the supermarket ever have stock for it?
      final hadSupermarketStock = isWeight ? smGrams > 0 : smUnits > 0;
      final reason = hadSupermarketStock
          ? SmartScanReason.exhaustedByCart
          : SmartScanReason.notInSupermarket;

      final added = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => SmartScanTransferDialog(
          product: product,
          supermarketUnits: smUnits,
          supermarketGrams: smGrams,
          cartUnits: cartUnits,
          cartGrams: cartGrams,
          stockroomUnits: srUnits,
          stockroomGrams: srGrams,
          reason: reason,
        ),
      );
      if (added == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ تم نقل المنتج من المخزن'),
            backgroundColor: Colors.green,
          ),
        );
      }
      _resetSearchField();
      return;
    }

    // 6) Truly exhausted — both supermarket-available and stockroom are 0.
    // Warn that the product isn't in stock anywhere and offer to add it to the
    // invoice regardless (the balance will go negative on checkout).
    final addAnyway = await showOutOfStockAddDialog(
      context,
      productName: product.nameAr,
    );
    if (addAnyway == true && mounted) {
      ref.read(posProvider.notifier).addItem(product);
    }
    _resetSearchField();
  }

  void _resetSearchField() {
    _clearSearchResults();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchController?.clear();
      _searchFocusNode?.requestFocus();
    });
  }

  // ── Manual product-search dropdown ─────────────────────────────────────────

  void _onPosSearchChanged(String text) {
    final q = text.trim().toLowerCase();
    if (q.isEmpty) {
      _clearSearchResults();
      return;
    }
    final all =
        ref.read(_posSearchProductsProvider).asData?.value ?? const <Product>[];
    final results = all
        .where(
          (p) =>
              p.nameAr.toLowerCase().contains(q) ||
              p.sku.toLowerCase().contains(q) ||
              (p.nameEn ?? '').toLowerCase().contains(q),
        )
        .take(12)
        .toList();
    setState(() {
      _searchResults = results;
      _searchHighlight = -1;
    });
    _showSearchOverlay();
  }

  /// Add the exact product the cashier picked (tap), then reset the field.
  void _pickSearchProduct(Product p) {
    _clearSearchResults();
    _searchController?.clear();
    _addToCart(p);
  }

  Future<void> _onPosSearchSubmit(String value) async {
    final query = value.trim();
    if (query.isEmpty) return;

    // 0) Scale barcode typed manually in the search field (same logic as the
    //    hardware-scanner path so cashiers can type barcodes if scanner fails).
    final scaleResult = ScaleBarcodeParser.tryParse(query);
    if (scaleResult != null) {
      _clearSearchResults();
      _searchController?.clear();
      await _handleGlobalBarcodeScan(query);
      return;
    }

    final all =
        ref.read(_posSearchProductsProvider).asData?.value ?? const <Product>[];

    // 1) Exact barcode/SKU match — the primary scan path.
    for (final p in all) {
      if (p.sku == query) {
        _pickSearchProduct(p);
        return;
      }
    }
    // 2) A row is highlighted (arrow keys) → take it.
    if (_searchHighlight >= 0 && _searchHighlight < _searchResults.length) {
      _pickSearchProduct(_searchResults[_searchHighlight]);
      return;
    }
    // 3) Exactly one match → unambiguous, add it.
    if (_searchResults.length == 1) {
      _pickSearchProduct(_searchResults.first);
      return;
    }
    // 4) Multiple matches → ambiguous; keep the list open so the cashier taps
    //    the right one (this is what was wrongly auto-picking before).
    if (_searchResults.isNotEmpty) return;
    // 5) Nothing matches — offer to register it with the typed value as barcode.
    if (mounted) await _promptRegisterUnknownProduct(query);
  }

  KeyEventResult _onSearchFieldKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_searchOverlay != null) {
        _clearSearchResults();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final hasList = _searchOverlay != null && _searchResults.isNotEmpty;
    if (!hasList) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(
        () => _searchHighlight = (_searchHighlight + 1) % _searchResults.length,
      );
      _showSearchOverlay();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(
        () => _searchHighlight =
            (_searchHighlight - 1 + _searchResults.length) %
            _searchResults.length,
      );
      _showSearchOverlay();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored; // let Enter reach onSubmitted
  }

  void _clearSearchResults() {
    _searchResults = const [];
    _searchHighlight = -1;
    _removeSearchOverlay();
    if (mounted) setState(() {});
  }

  void _showSearchOverlay() {
    if (_searchResults.isEmpty) {
      _removeSearchOverlay();
      return;
    }
    if (_searchOverlay != null) {
      _searchOverlay!.markNeedsBuild();
      return;
    }
    _searchOverlay = OverlayEntry(builder: (_) => _buildSearchDropdown());
    Overlay.of(context).insert(_searchOverlay!);
  }

  void _removeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  Widget _buildSearchDropdown() {
    final width = _searchLink.leaderSize?.width ?? 400.0;
    final palette = PosPalette.of(ref);
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _searchLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        offset: const Offset(0, 4),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.border),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: _searchResults.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: palette.border),
                  itemBuilder: (_, i) {
                    final p = _searchResults[i];
                    final hl = i == _searchHighlight;
                    return Material(
                      color: hl ? palette.surfaceRaised : palette.surface,
                      child: InkWell(
                        onTap: () => _pickSearchProduct(p),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.nameAr,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'كود: ${p.sku}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${MoneyUtils.formatShort(p.sellPrice)} ج.م',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: palette.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Completes the sale normally. When [printReceipt] is false (the "دفع بدون
  /// ريسيت" button), the invoice/payment/stock-deduction all happen exactly
  /// as usual — only the physical receipt print is skipped.
  Future<void> _pay({bool printReceipt = true}) async {
    final posState = ref.read(posProvider);
    if (posState.items.isEmpty) return;

    const method = 'cash';

    final auth = ref.read(authProvider);
    final userId = auth.user?.id ?? 1;

    final lines = posState.items
        .map(
          (i) => ReceiptLine(
            name: i.product.nameAr,
            qtyUnits: i.qtyUnits,
            qtyGrams: i.qtyGrams,
            unitPrice: i.product.sellPrice,
            lineTotal: i.lineTotal,
          ),
        )
        .toList();

    final result = await ref
        .read(posProvider.notifier)
        .checkout(cashierId: userId, paymentMethod: method);

    if (mounted) {
      if (!result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'فشل البيع'),
            backgroundColor: Colors.red,
          ),
        );
      } else {
        // Invalidate cached inventory dashboard so balances reflect this sale.
        ref.read(inventoryRefreshProvider.notifier).state++;
        setState(() => _generateInvoice());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تمت عملية البيع بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
        if (printReceipt) {
          await _printReceipt(
            lines,
            posState,
            method,
            auth,
            result.invoiceId!,
            barcode: result.barcode,
            invoiceNumber: result.invoiceNumber ?? 0,
          );
        }
      }
    }
  }

  Future<void> _printReceipt(
    List<ReceiptLine> lines,
    PosState posState,
    String method,
    AuthState auth,
    int invoiceId, {
    String? barcode,
    int invoiceNumber = 0,
  }) async {
    final settings = ref.read(settingsProvider);
    final printer = ref.read(receiptPrinterProvider);

    final receiptData = ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress.isNotEmpty
          ? settings.storeAddress
          : null,
      storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
      invoiceId: invoiceId,
      invoiceNumber: invoiceNumber,
      barcode: barcode,
      lines: lines,
      subtotal: posState.subtotal,
      discount: posState.discount,
      total: posState.total,
      paymentMethod: method,
      createdAt: DateTime.now(),
      // The shift owns the display name (entered on open); fall back to the
      // user record only if the shift has no name (legacy shifts).
      cashierName: (posState.activeShift?.cashierName.isNotEmpty ?? false)
          ? posState.activeShift!.cashierName
          : auth.user?.name,
    );

    final port = settings.printerPort;
    if (port.isNotEmpty) {
      final err = await printer.printReceiptAsImage(context, port, receiptData);
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: Colors.orange),
        );
      }
    }
  }

  Future<void> _closeShift(PosState posState) async {
    final shift = posState.activeShift;
    if (shift == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لا توجد وردية مفتوحة'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    final db = ref.read(databaseProvider);
    final invoices = await (db.select(
      db.invoices,
    )..where((i) => i.shiftId.equals(shift.id))).get();
    final salesTotal = invoices.fold<int>(0, (s, i) => s + i.total);

    final drawerReceipts =
        await (db.select(db.goodsReceipts)..where(
              (r) =>
                  r.fromDrawer.equals(true) &
                  r.createdAt.isBiggerThanValue(shift.openedAt),
            ))
            .get();
    final drawerDeductions = drawerReceipts.fold<int>(
      0,
      (s, r) => s + r.totalCost,
    );
    final expected = shift.openingFloat + salesTotal - drawerDeductions;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => _CloseShiftDialog(
        openingFloat: shift.openingFloat,
        salesTotal: salesTotal,
        drawerDeductions: drawerDeductions,
        expectedCash: expected,
      ),
    );
    if (confirm != true || !mounted) return;

    // Ask whether to print the shift report — shown right after confirming the
    // close (before the screen transitions) so it always appears.
    final printIt = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تقرير الوردية'),
        content: const Text('هل تريد طباعة تقرير الوردية؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تخطي'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.print, size: 18),
            label: const Text('طباعة التقرير'),
          ),
        ],
      ),
    );
    if (!mounted) return;

    final error = await ref.read(posProvider.notifier).closeShift(expected);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'تم إغلاق الوردية'),
        backgroundColor: error != null ? Colors.red : Colors.green,
      ),
    );
    if (error == null) {
      if (printIt == true) {
        await _printShiftReport(shift, invoices, drawerDeductions, expected);
      }
      if (mounted) setState(() => _showShiftDialog = true);
    }
  }

  Future<void> _printShiftReport(
    Shift shift,
    List<Invoice> invoices,
    int drawerDeductions,
    int expectedCash,
  ) async {
    final db = ref.read(databaseProvider);
    final auth = ref.read(authProvider);
    final settings = ref.read(settingsProvider);
    final printerName = settings.printerPort;
    if (printerName.isEmpty) return;

    final returns = await (db.select(
      db.returns,
    )..where((r) => r.shiftId.equals(shift.id))).get();

    final goodsReceipts =
        await (db.select(db.goodsReceipts)
              ..where(
                (r) =>
                    r.createdAt.isBiggerThanValue(shift.openedAt) &
                    r.createdAt.isSmallerThanValue(DateTime.now()),
              )
              ..orderBy([(r) => OrderingTerm(expression: r.createdAt)]))
            .get();

    final data = ShiftReportData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress.isNotEmpty
          ? settings.storeAddress
          : null,
      storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
      shiftId: shift.id,
      shiftNumber: shift.shiftNumber,
      cashierName: shift.cashierName.isNotEmpty
          ? shift.cashierName
          : auth.user?.name,
      openedAt: shift.openedAt,
      closedAt: DateTime.now(),
      openingFloat: shift.openingFloat,
      invoices: invoices
          .map(
            (i) => ShiftReportInvoice(
              id: i.id,
              total: i.total,
              createdAt: i.createdAt,
            ),
          )
          .toList(),
      returns: returns
          .map(
            (r) => ShiftReportReturn(
              id: r.id,
              totalValue: r.totalValuePiastres,
              createdAt: r.createdAt,
            ),
          )
          .toList(),
      goodsReceipts: goodsReceipts
          .map(
            (gr) => ShiftReportGoodsReceipt(
              id: gr.id,
              totalCost: gr.totalCost,
              fromDrawer: gr.fromDrawer,
              createdAt: gr.createdAt,
            ),
          )
          .toList(),
      drawerDeductions: drawerDeductions,
      expectedCash: expectedCash,
    );

    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printShiftReportAsImage(
      context,
      printerName,
      data,
    );
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.orange),
      );
    }
  }

  PreferredSizeWidget _buildAppBar(PosState posState) {
    return _PosAppBar(
      onLockSession: _openAdminPanel,
      onCloseShift: () => _closeShift(ref.read(posProvider)),
      onOpenShift: _doOpenShift,
      onGoodsReceipt: _openGoodsReceivingDialog,
      onOpenReturn: _openReturnDialog,
      onOpenHeld: _openHeldOrders,
      onOpenShiftOrders: _openShiftOrders,
      onOpenAdmin: _openAdminPanel,
    );
  }

  /// Opens the admin PIN gate. On success the session is elevated to owner and
  /// we navigate into the admin dashboard.
  Future<void> _openAdminPanel() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AdminPinDialog(),
    );
    if (ok == true && mounted) context.go('/dashboard');
  }

  void _openShiftOrders() {
    final shift = ref.read(posProvider).activeShift;
    if (shift == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('لا توجد وردية مفتوحة')));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => _ShiftOrdersDialog(
        shiftId: shift.id,
        onReprint: (invoice) => _printInvoice(invoice),
      ),
    );
  }

  /// Rebuilds a [ReceiptData] from a stored invoice + its lines and reprints
  /// it through the existing image-based receipt pipeline.
  Future<void> _printInvoice(Invoice invoice) async {
    final settings = ref.read(settingsProvider);
    final port = settings.printerPort;
    if (port.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لم يتم تحديد طابعة'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    final db = ref.read(databaseProvider);
    final lines = await (db.select(
      db.invoiceLines,
    )..where((l) => l.invoiceId.equals(invoice.id))).get();
    final payment =
        await (db.select(db.payments)
              ..where((p) => p.invoiceId.equals(invoice.id))
              ..limit(1))
            .getSingleOrNull();

    final receipt = ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress.isNotEmpty
          ? settings.storeAddress
          : null,
      storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
      invoiceId: invoice.id,
      invoiceNumber: invoice.number,
      barcode: invoice.barcode,
      lines: lines
          .map(
            (l) => ReceiptLine(
              name: l.productName,
              qtyUnits: l.qtyUnits,
              qtyGrams: l.qtyGrams,
              unitPrice: l.unitPrice,
              lineTotal: l.lineTotal,
            ),
          )
          .toList(),
      subtotal: invoice.subtotal,
      discount: invoice.discount,
      total: invoice.total,
      amountReceived: payment?.amount ?? invoice.total,
      change: payment?.changeGiven ?? 0,
      paymentMethod: payment?.method ?? 'cash',
      createdAt: invoice.createdAt,
    );

    if (!mounted) return;
    final printer = ref.read(receiptPrinterProvider);
    final err = await printer.printReceiptAsImage(context, port, receipt);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? '✓ تم إرسال الفاتورة للطباعة'),
        backgroundColor: err != null ? Colors.orange : Colors.green,
      ),
    );
  }

  Future<void> _openGoodsReceivingDialog() async {
    await _showSlideDialog(
      child: GoodsReceivingDialog(
        onSuccess: (msg) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg), backgroundColor: Colors.green),
            );
          }
        },
      ),
    );
    if (mounted) _searchFocusNode?.requestFocus();
  }

  void _suspendOrder() {
    final posState = ref.read(posProvider);
    if (posState.items.isEmpty) return;
    ref.read(heldOrdersProvider.notifier).hold(posState.items, posState.total);
    ref.read(posProvider.notifier).clearCart();
    if (mounted) {
      setState(_generateInvoice);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تعليق الطلب'),
          backgroundColor: VelocityColors.onSurfaceVariant,
        ),
      );
    }
  }

  Future<void> _openHeldOrders() async {
    final resumed = await showDialog<HeldOrder>(
      context: context,
      builder: (_) => const _HeldOrdersDialog(),
    );
    if (resumed == null || !mounted) return;

    // If the current cart has items, hold it first so nothing is lost.
    final current = ref.read(posProvider);
    if (current.items.isNotEmpty) {
      ref.read(heldOrdersProvider.notifier).hold(current.items, current.total);
    }
    ref.read(posProvider.notifier).loadCart(resumed.items);
    ref.read(heldOrdersProvider.notifier).remove(resumed.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم استرجاع الطلب المعلق'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }

  Future<void> _openWeightPanel() async {
    if (ref.read(posProvider).activeShift == null) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (_, anim, __, c) => SlideTransition(
        position: Tween<Offset>(
          // RTL: slide in from the visual left → text-right
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: c,
      ),
      pageBuilder: (_, __, ___) => const WeightProductsPanel(),
    );
    if (mounted) _searchFocusNode?.requestFocus();
  }

  Future<void> _openReturnDialog() async {
    if (ref.read(posProvider).activeShift == null) return;
    await _showSlideDialog(
      child: ReturnDialog(
        onSuccess: (msg) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(msg), backgroundColor: Colors.green),
            );
          }
        },
      ),
    );
    if (mounted) _searchFocusNode?.requestFocus();
  }

  /// Shared `showGeneralDialog` wrapper — slide-up + fade transition.
  /// `barrierDismissible: true` lets the cashier tap anywhere outside the
  /// dialog to close it. Each dialog body wraps itself in a `PopScope` so
  /// the barrier-tap still runs the dirty-state confirmation when needed.
  Future<void> _showSlideDialog({required Widget child}) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (_, anim, __, c) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: FadeTransition(opacity: anim, child: c),
      ),
      pageBuilder: (_, __, ___) => child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final posState = ref.watch(posProvider);
    // Keep the product list loaded so the search filters it synchronously.
    ref.watch(_posSearchProductsProvider);

    if (posState.activeShift == null &&
        !_showShiftDialog &&
        !_reloadingShift &&
        _recoverableShift == null) {
      _reloadingShift = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _checkShift();
      });
    }

    // ── Shift recovery banner (previous shift auto-closed) ─────────────────
    if (_recoverableShift != null) {
      return Scaffold(
        appBar: _buildAppBar(posState),
        body: ShiftRecoveryBanner(
          shift: _recoverableShift!,
          onStartNew: _startNewAfterRecovery,
          onRequestResume: _requestResumeFromBanner,
        ),
      );
    }

    // ── Shift open dialog ──────────────────────────────────────────────────
    if (_showShiftDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _prefillCashierName();
      });
      return Scaffold(
        appBar: _buildAppBar(posState),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: 420,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VelocityColors.outlineVariant),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.power_settings_new,
                    size: 56,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'فتح وردية جديدة',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 24),
                  // اسم الكاشير
                  const Text(
                    'اسم الكاشير',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _nameCtrl,
                    focusNode: _nameFocus,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.name,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[؀-ۿa-zA-Z\s]'),
                      ),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'أدخل اسم الكاشير...',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // رأس المال في الدرج
                  const Text(
                    'رأس المال في الدرج',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _floatCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) {
                      if (_cashierNameValid) _doOpenShift();
                    },
                    decoration: const InputDecoration(
                      hintText: 'مثلاً: 500',
                      prefixIcon: Icon(Icons.money),
                      suffixText: 'ج.م',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _cashierNameValid ? _doOpenShift : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text(
                        'فتح الوردية',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // ── Main POS screen ────────────────────────────────────────────────────
    final palette = PosPalette.of(ref);
    return Scaffold(
      backgroundColor: palette.scaffoldBg,
      appBar: _buildAppBar(posState),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: SizedBox(
              height: 64,
              child: CompositedTransformTarget(
                link: _searchLink,
                child: TextField(
                  autofocus: true,
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _onPosSearchChanged,
                  onSubmitted: _onPosSearchSubmit,
                  decoration: InputDecoration(
                    hintText: 'امسح الباركود أو ابحث عن المنتج...',
                    hintStyle: TextStyle(
                      fontSize: 16,
                      color: palette.textMuted,
                    ),
                    prefixIcon: Icon(
                      Icons.qr_code_scanner,
                      color: palette.textPrimary,
                    ),
                    filled: true,
                    fillColor: palette.surface,
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: palette.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: palette.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: palette.primary, width: 2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Main panels — invoice & summary (right) + products grid (left)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final invoiceColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _PosInvoicePanel(
                          items: posState.items,
                          invoiceNumber: _invoiceNumber,
                          invoiceDate: _invoiceDate,
                          onClearCart: () =>
                              ref.read(posProvider.notifier).clearCart(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PosSummaryPanel(
                        itemsCount: posState.items.length,
                        subtotal: posState.subtotal,
                        tax: posState.tax,
                        discount: posState.discount,
                        total: posState.total,
                        onPay: posState.items.isEmpty ? null : _pay,
                        onPayNoReceipt: posState.items.isEmpty
                            ? null
                            : () => _pay(printReceipt: false),
                        onOpenWeightPanel: null,
                        onSuspend: _suspendOrder,
                        onDiscountChanged: (v) =>
                            ref.read(posProvider.notifier).setDiscount(v),
                      ),
                    ],
                  );

                  // Products panel hidden → invoice fills the width, with a
                  // slim strip on the left to bring the products back.
                  if (_productsCollapsed) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: invoiceColumn),
                        const SizedBox(width: 10),
                        _CollapsedProductsStrip(
                          onExpand: () => _setProductsCollapsed(false),
                        ),
                      ],
                    );
                  }

                  const dividerWidth = 20.0;
                  final available = constraints.maxWidth - dividerWidth;
                  final invoiceW = available * _invoiceFraction;
                  final productsW = available - invoiceW;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: invoiceW, child: invoiceColumn),
                      // Draggable divider — resize the invoice/products split.
                      MouseRegion(
                        cursor: SystemMouseCursors.resizeColumn,
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragUpdate: (d) {
                            setState(() {
                              _invoiceFraction =
                                  (_invoiceFraction - d.delta.dx / available)
                                      .clamp(
                                        _minInvoiceFraction,
                                        _maxInvoiceFraction,
                                      );
                            });
                          },
                          onHorizontalDragEnd: (_) => _saveInvoiceFraction(),
                          child: SizedBox(
                            width: dividerWidth,
                            child: Center(
                              child: Container(
                                width: 5,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: VelocityColors.onSurfaceVariant,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Left: permanent products grid
                      SizedBox(
                        width: productsW,
                        child: PosWeightGrid(
                          onPieceTap: _addToCart,
                          showWeight: _showWeight,
                          showOther: _showOther,
                          onToggleWeight: (v) => _setShowWeight(v),
                          onToggleOther: (v) => _setShowOther(v),
                          onCollapse: () => _setProductsCollapsed(true),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slim vertical bar shown in place of the products panel when it's collapsed.
/// Tapping it brings the products panel back.
class _CollapsedProductsStrip extends ConsumerWidget {
  final VoidCallback onExpand;
  const _CollapsedProductsStrip({required this.onExpand});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = PosPalette.of(ref);
    return SizedBox(
      width: 46,
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onExpand,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chevron_left, color: palette.primary),
                const SizedBox(height: 10),
                Icon(
                  Icons.inventory_2_outlined,
                  size: 20,
                  color: palette.primary,
                ),
                const SizedBox(height: 10),
                RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    'المنتجات',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Invoice Panel
// ─────────────────────────────────────────────────────────────────────────────

class _PosInvoicePanel extends ConsumerWidget {
  final List<CartItem> items;
  final VoidCallback onClearCart;
  final String invoiceNumber;
  final String invoiceDate;

  const _PosInvoicePanel({
    required this.items,
    required this.onClearCart,
    required this.invoiceNumber,
    required this.invoiceDate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = PosPalette.of(ref);
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.border)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // العنوان في نص السكشن
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'فاتورة جديدة',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'رقم الفاتورة: $invoiceNumber | التاريخ: $invoiceDate',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (items.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: onClearCart,
                      style: TextButton.styleFrom(
                        foregroundColor: palette.danger,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        '#مسح الكل',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Column headers
          if (items.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: palette.border)),
                color: palette.surfaceRaised,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'المنتج',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'السعر',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'الكمية',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'المجموع',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),

          // Items list
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Opacity(
                          opacity: 0.5,
                          child: StoreLogoImage(width: 200, height: 200),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'السلة فارغة',
                          style: TextStyle(
                            fontSize: 16,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: items.length,
                    itemBuilder: (_, i) => _InvoiceRow(
                      key: ValueKey(items[i].lineId),
                      item: items[i],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Invoice Row — editable quantity + delete button
// ─────────────────────────────────────────────────────────────────────────────

class _InvoiceRow extends ConsumerStatefulWidget {
  final CartItem item;
  const _InvoiceRow({super.key, required this.item});

  @override
  ConsumerState<_InvoiceRow> createState() => _InvoiceRowState();
}

class _InvoiceRowState extends ConsumerState<_InvoiceRow> {
  late final TextEditingController _qtyCtrl;
  late final FocusNode _qtyFocus;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: widget.item.qtyUnits.toString());
    _qtyFocus = FocusNode();
  }

  @override
  void didUpdateWidget(_InvoiceRow old) {
    super.didUpdateWidget(old);
    // Sync controller when external state changes, but not while editing
    if (old.item.qtyUnits != widget.item.qtyUnits && !_qtyFocus.hasFocus) {
      _qtyCtrl.text = widget.item.qtyUnits.toString();
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _qtyFocus.dispose();
    super.dispose();
  }

  void _applyQty(String value) {
    final qty = int.tryParse(value.trim()) ?? 0;
    if (qty <= 0) {
      ref.read(posProvider.notifier).removeItem(widget.item.product.id);
    } else {
      ref.read(posProvider.notifier).updateQty(widget.item.product.id, qty);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWeight = widget.item.product.type == 'weight';
    final palette = PosPalette.of(ref);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: palette.border.withOpacity(0.6)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Row(
          children: [
            // Product name + SKU
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: palette.surfaceRaised,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.inventory_2,
                      size: 22,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.product.nameAr,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'كود: ${widget.item.product.sku}',
                          style: TextStyle(
                            fontSize: 11,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Unit price
            Expanded(
              flex: 2,
              child: Text(
                MoneyUtils.formatShort(widget.item.product.sellPrice),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: palette.textSecondary,
                ),
              ),
            ),
            // Qty — editable for piece, read-only for weight
            Expanded(
              flex: 2,
              child: Center(
                child: isWeight
                    ? Text(
                        '${(widget.item.qtyGrams / 1000).toStringAsFixed(3)} كجم',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      )
                    : SizedBox(
                        width: 68,
                        child: TextField(
                          controller: _qtyCtrl,
                          focusNode: _qtyFocus,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: palette.surfaceRaised,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: palette.border),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: palette.primary,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onSubmitted: _applyQty,
                          onTapOutside: (_) => _applyQty(_qtyCtrl.text),
                        ),
                      ),
              ),
            ),
            // Line total
            Expanded(
              flex: 2,
              child: Text(
                MoneyUtils.formatShort(widget.item.lineTotal),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ),
            // Delete button
            SizedBox(
              width: 40,
              child: IconButton(
                onPressed: () => ref
                    .read(posProvider.notifier)
                    .removeLine(widget.item.lineId),
                icon: const Icon(Icons.delete_outline, size: 18),
                color: palette.danger,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                tooltip: 'حذف',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary Panel
// ─────────────────────────────────────────────────────────────────────────────

/// Invoice-level discount input (fixed amount in ج.م). Capped at the subtotal
/// by the notifier, so the total never goes below zero.
class _DiscountField extends ConsumerStatefulWidget {
  final int discount;
  final int subtotal;
  final ValueChanged<int> onChanged;

  const _DiscountField({
    required this.discount,
    required this.subtotal,
    required this.onChanged,
  });

  @override
  ConsumerState<_DiscountField> createState() => _DiscountFieldState();
}

class _DiscountFieldState extends ConsumerState<_DiscountField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.discount > 0
          ? MoneyUtils.formatInvoice(widget.discount)
          : '',
    );
    _focusNode = FocusNode()..addListener(_handleFocusChanged);
  }

  void _handleFocusChanged() => setState(() {});

  @override
  void didUpdateWidget(_DiscountField old) {
    super.didUpdateWidget(old);
    // Clear the field when the discount is reset elsewhere (e.g. cart cleared).
    if (widget.discount == 0 && old.discount != 0 && _ctrl.text.isNotEmpty) {
      _ctrl.clear();
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChanged)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = PosPalette.of(ref);
    final accent = palette.warning;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: _focusNode.hasFocus
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : const [],
      ),
      child: TextField(
        controller: _ctrl,
        focusNode: _focusNode,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.end,
        decoration: InputDecoration(
          labelText: 'الخصم',
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          labelStyle: TextStyle(
            color: palette.textSecondary,
            fontWeight: FontWeight.w700,
          ),
          floatingLabelStyle: TextStyle(
            color: accent,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
          hintText: '0.00',
          hintStyle: TextStyle(color: palette.textMuted),
          prefixIcon: Icon(Icons.percent_rounded, size: 19, color: accent),
          prefixIconConstraints: const BoxConstraints(minWidth: 42),
          suffixText: 'ج.م',
          suffixStyle: TextStyle(
            color: palette.textSecondary,
            fontWeight: FontWeight.w700,
          ),
          filled: true,
          fillColor: _focusNode.hasFocus
              ? accent.withValues(alpha: palette.isDark ? 0.10 : 0.06)
              : palette.surfaceRaised,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: palette.borderStrong),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: accent, width: 1.8),
          ),
        ),
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: palette.textPrimary,
        ),
        onChanged: (v) => widget.onChanged(MoneyUtils.parse(v)),
      ),
    );
  }
}

class _PosSummaryPanel extends ConsumerWidget {
  final int itemsCount;
  final int subtotal;
  final int tax;
  final int discount;
  final int total;
  final VoidCallback? onPay;
  final VoidCallback? onPayNoReceipt;
  final VoidCallback? onOpenWeightPanel;
  final VoidCallback? onSuspend;
  final ValueChanged<int> onDiscountChanged;

  const _PosSummaryPanel({
    required this.itemsCount,
    required this.subtotal,
    required this.tax,
    required this.discount,
    required this.total,
    required this.onPay,
    required this.onPayNoReceipt,
    required this.onOpenWeightPanel,
    required this.onSuspend,
    required this.onDiscountChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = itemsCount == 0;
    final palette = PosPalette.of(ref);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Discount + Total side by side.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Total — on the right (RTL first child).
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceRaised,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الإجمالي',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.textSecondary,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              MoneyUtils.formatInvoice(total),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: palette.primary,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                'ج.م',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Discount — on the left.
              Expanded(
                flex: 4,
                child: _DiscountField(
                  discount: discount,
                  subtotal: subtotal,
                  onChanged: onDiscountChanged,
                ),
              ),
            ],
          ),
        ),

        // Weight products panel button — only when a callback is provided
        // (the permanent weight grid replaces it on the main POS screen).
        if (onOpenWeightPanel != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: onOpenWeightPanel,
              icon: const Icon(Icons.scale_outlined, size: 20),
              label: const Text(
                'منتجات الوزن',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.textPrimary,
                backgroundColor: palette.surfaceRaised,
                side: BorderSide(color: palette.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                disabledForegroundColor: palette.textMuted,
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Pay + Pay-without-receipt + Suspend side by side.
        Row(
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: onPay,
                  icon: const Icon(Icons.payments_outlined, size: 20),
                  label: const Text(
                    'دفع',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: palette.onPrimary,
                    disabledBackgroundColor: palette.borderStrong,
                    disabledForegroundColor: palette.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: onPayNoReceipt,
                  icon: const Icon(Icons.receipt_long_outlined, size: 16),
                  label: const Text(
                    'دفع بدون ريسيت',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.primary,
                    disabledForegroundColor: palette.textMuted,
                    side: BorderSide(color: palette.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: SizedBox(
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: isEmpty ? null : onSuspend,
                  icon: const Icon(Icons.pause_circle_outline, size: 16),
                  label: const Text('تعليق', style: TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.textSecondary,
                    disabledForegroundColor: palette.textMuted,
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary Row
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final String label;
  final int value;
  final bool bold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        valueColor ?? (bold ? Theme.of(context).colorScheme.primary : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: bold ? 15 : 13,
              color: VelocityColors.onSurfaceVariant,
            ),
          ),
          Text(
            MoneyUtils.formatShort(value.abs()),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              fontSize: bold ? 15 : 13,
              color: color ?? VelocityColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Payment Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _PaymentDialog extends StatefulWidget {
  final int total;

  const _PaymentDialog({required this.total});

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  String _method = 'cash';
  final _amountCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = (widget.total / 100).toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('الدفع'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'المطلوب: ${MoneyUtils.formatShort(widget.total)}',
            style: const TextStyle(fontSize: 20),
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'cash', label: Text('نقداً')),
              ButtonSegment(value: 'card', label: Text('بطاقة')),
            ],
            selected: {_method},
            onSelectionChanged: (v) => setState(() => _method = v.first),
          ),
          if (_method == 'cash') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              decoration: const InputDecoration(labelText: 'المبلغ النقدي'),
              keyboardType: TextInputType.number,
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _method),
          child: const Text('تأكيد'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Close Shift Dialog
// ─────────────────────────────────────────────────────────────────────────────

class _CloseShiftDialog extends StatelessWidget {
  final int openingFloat;
  final int salesTotal;
  final int drawerDeductions;
  final int expectedCash;

  const _CloseShiftDialog({
    required this.openingFloat,
    required this.salesTotal,
    required this.drawerDeductions,
    required this.expectedCash,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إغلاق الوردية'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryRow(label: 'رأس المال الافتتاحي', value: openingFloat),
          const Divider(),
          _SummaryRow(label: 'إجمالي المبيعات', value: salesTotal),
          if (drawerDeductions > 0) ...[
            const Divider(height: 2),
            _SummaryRow(
              label: 'مشتريات من الدرج',
              value: -drawerDeductions,
              valueColor: Colors.red,
            ),
          ],
          const Divider(height: 2),
          _SummaryRow(
            label: 'الإجمالي المتوقع',
            value: expectedCash,
            bold: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.check),
          label: const Text('تأكيد الإغلاق'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Held orders dialog
// ─────────────────────────────────────────────────────────────────────────────

class _HeldOrdersDialog extends ConsumerWidget {
  const _HeldOrdersDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final held = ref.watch(heldOrdersProvider);
    return Dialog(
      backgroundColor: VelocityColors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
      child: SizedBox(
        width: 560,
        height: 560,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.pause_circle_outline,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'الطلبات المعلقة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: held.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 56,
                            color: VelocityColors.outlineVariant,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'لا توجد طلبات معلقة',
                            style: TextStyle(
                              color: VelocityColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: held.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final o = held[i];
                        final t = o.createdAt;
                        final time =
                            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: VelocityColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: VelocityColors.outlineVariant,
                            ),
                          ),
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
                                          'طلب معلق #${i + 1}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${o.itemCount} صنف  •  $time  •  ${MoneyUtils.formatInvoice(o.total)} ج.م',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color:
                                                VelocityColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => ref
                                        .read(heldOrdersProvider.notifier)
                                        .remove(o.id),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: Color(0xFFEF4444),
                                    ),
                                    tooltip: 'حذف',
                                  ),
                                  const SizedBox(width: 4),
                                  ElevatedButton.icon(
                                    onPressed: () =>
                                        Navigator.of(context).pop(o),
                                    icon: const Icon(
                                      Icons.play_arrow,
                                      size: 18,
                                    ),
                                    label: const Text('استرجاع'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF16A34A),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                              // ── تفاصيل أصناف الطلب ──
                              const SizedBox(height: 10),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              ...o.items.map((it) {
                                final isWeight = it.product.type == 'weight';
                                final qtyLabel = isWeight
                                    ? '${it.qtyGrams} جرام'
                                    : '×${it.qtyUnits}';
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.chevron_left,
                                        size: 16,
                                        color: VelocityColors.onSurfaceVariant,
                                      ),
                                      Expanded(
                                        child: Text(
                                          it.product.nameAr,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color:
                                                VelocityColors.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        qtyLabel,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              VelocityColors.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        '${MoneyUtils.formatInvoice(it.lineTotal)} ج.م',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: VelocityColors.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ShiftOrdersDialog — lists ALL completed invoices of the current shift, with
// a reprint button for each. Read-only query, no business-logic changes.
// ─────────────────────────────────────────────────────────────────────────────

/// An invoice paired with its line items, for the shift-orders detail view.
class _ShiftOrder {
  final Invoice invoice;
  final List<InvoiceLine> lines;
  const _ShiftOrder(this.invoice, this.lines);
}

class _ShiftOrdersDialog extends ConsumerStatefulWidget {
  final int shiftId;
  final void Function(Invoice invoice) onReprint;

  const _ShiftOrdersDialog({required this.shiftId, required this.onReprint});

  @override
  ConsumerState<_ShiftOrdersDialog> createState() => _ShiftOrdersDialogState();
}

class _ShiftOrdersDialogState extends ConsumerState<_ShiftOrdersDialog> {
  late Future<List<_ShiftOrder>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_ShiftOrder>> _load() async {
    final db = ref.read(databaseProvider);
    final invoices =
        await (db.select(db.invoices)
              ..where((i) => i.shiftId.equals(widget.shiftId))
              ..orderBy([(i) => OrderingTerm.desc(i.id)]))
            .get();
    final orders = <_ShiftOrder>[];
    for (final inv in invoices) {
      final lines = await (db.select(
        db.invoiceLines,
      )..where((l) => l.invoiceId.equals(inv.id))).get();
      orders.add(_ShiftOrder(inv, lines));
    }
    return orders;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 40),
      child: SizedBox(
        width: 580,
        height: 600,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'جميع طلبات الوردية',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'إغلاق',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<_ShiftOrder>>(
                future: _future,
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final orders = snap.data!;
                  if (orders.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 56,
                            color: VelocityColors.outlineVariant,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'لا توجد طلبات في هذه الوردية',
                            style: TextStyle(
                              color: VelocityColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final total = orders.fold<int>(
                    0,
                    (s, o) => s + o.invoice.total,
                  );
                  return Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        color: VelocityColors.surfaceContainerLow,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'عدد الطلبات: ${orders.length}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: VelocityColors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'إجمالي المبيعات: ${MoneyUtils.formatInvoice(total)} ج.م',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: VelocityColors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: orders.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, idx) => _OrderDetailCard(
                            order: orders[idx],
                            onReprint: widget.onReprint,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _OrderDetailCard — one shift invoice rendered as a collapsible card: the
// header (summary) is always shown; tapping expands/collapses the items table.
// ─────────────────────────────────────────────────────────────────────────────

class _OrderDetailCard extends StatefulWidget {
  final _ShiftOrder order;
  final void Function(Invoice invoice) onReprint;

  const _OrderDetailCard({required this.order, required this.onReprint});

  @override
  State<_OrderDetailCard> createState() => _OrderDetailCardState();
}

class _OrderDetailCardState extends State<_OrderDetailCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final inv = order.invoice;
    final t = inv.createdAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final barcode = inv.barcode ?? '';

    return Container(
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VelocityColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── رأس الفاتورة (قابل للضغط للطي/الفتح) ──
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              color: VelocityColors.surfaceContainerLow,
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _expanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: VelocityColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'فاتورة #${inv.number}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: VelocityColors.onSurface,
                              ),
                            ),
                            if (barcode.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: VelocityColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: VelocityColors.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 14,
                                      color: VelocityColors.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'باركود: $barcode',
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: VelocityColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$time  •  ${order.lines.length} صنف  •  ${MoneyUtils.formatInvoice(inv.total)} ج.م',
                          style: TextStyle(
                            fontSize: 12,
                            color: VelocityColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => widget.onReprint(inv),
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('طباعة'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VelocityColors.onSurface,
                      side: BorderSide(color: VelocityColors.outlineVariant),
                      backgroundColor: VelocityColors.surfaceContainerLowest,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ── جدول الأصناف + الإجمالي (يظهر عند الفتح فقط) ──
          if (_expanded) ...[
            Table(
              border: TableBorder.symmetric(
                inside: BorderSide(color: VelocityColors.outlineVariant),
              ),
              columnWidths: const {
                0: FlexColumnWidth(4),
                1: FlexColumnWidth(2),
                2: FlexColumnWidth(2.2),
                3: FlexColumnWidth(2.2),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: VelocityColors.surfaceContainerLow,
                  ),
                  children: [
                    _OrderCell('الصنف', header: true),
                    _OrderCell('الكمية', header: true, align: TextAlign.center),
                    _OrderCell('السعر', header: true, align: TextAlign.center),
                    _OrderCell(
                      'الإجمالي',
                      header: true,
                      align: TextAlign.center,
                    ),
                  ],
                ),
                ...order.lines.map((l) {
                  final qty = l.qtyGrams > 0
                      ? '${l.qtyGrams} جم'
                      : '${l.qtyUnits}';
                  return TableRow(
                    children: [
                      _OrderCell(l.productName),
                      _OrderCell(qty, align: TextAlign.center),
                      _OrderCell(
                        MoneyUtils.formatInvoice(l.unitPrice),
                        align: TextAlign.center,
                      ),
                      _OrderCell(
                        MoneyUtils.formatInvoice(l.lineTotal),
                        align: TextAlign.center,
                        bold: true,
                      ),
                    ],
                  );
                }),
              ],
            ),
            // ── إجمالي الفاتورة ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: VelocityColors.surfaceContainerLow,
                border: Border(
                  top: BorderSide(color: VelocityColors.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'إجمالي الفاتورة',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${MoneyUtils.formatInvoice(inv.total)} ج.م',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: VelocityColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderCell extends StatelessWidget {
  final String text;
  final bool header;
  final bool bold;
  final TextAlign align;

  const _OrderCell(
    this.text, {
    this.header = false,
    this.bold = false,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: header ? 12 : 13,
          fontWeight: header || bold ? FontWeight.w700 : FontWeight.w400,
          color: header
              ? VelocityColors.onSurfaceVariant
              : VelocityColors.onSurface,
        ),
      ),
    );
  }
}
