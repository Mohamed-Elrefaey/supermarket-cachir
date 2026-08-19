import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/features/goods_receiving/presentation/goods_receiving_body.dart';

/// POS-overlay variant of the Goods Receiving flow.
/// Wraps the shared [GoodsReceivingBody] inside a Dialog container so the
/// cashier can register a receipt without leaving the POS screen.
class GoodsReceivingDialog extends ConsumerStatefulWidget {
  /// Callback invoked AFTER the dialog is dismissed on success.
  /// The POS screen uses this to show a SnackBar on its own surface.
  final void Function(String message)? onSuccess;

  const GoodsReceivingDialog({super.key, this.onSuccess});

  @override
  ConsumerState<GoodsReceivingDialog> createState() =>
      _GoodsReceivingDialogState();
}

class _GoodsReceivingDialogState extends ConsumerState<GoodsReceivingDialog> {
  final _bodyKey = GlobalKey<GoodsReceivingBodyState>();

  Future<void> _close() async {
    final state = _bodyKey.currentState;
    if (state != null && state.hasUnsavedItems) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('إلغاء الاستلام'),
          content: const Text(
            'هل تريد إلغاء الاستلام؟ لن يتم حفظ المنتجات المضافة.',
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final dialogWidth = size.width - 96 < 860 ? size.width - 96 : 860.0;
    final dialogHeight = size.height - 64 < 680 ? size.height - 64 : 680.0;

    // Always intercept the pop and route through `_close()` — it reads
    // `hasUnsavedItems` live from the body via the GlobalKey, which is
    // never stale (unlike reading it here in this build method).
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
              // ── Custom dialog "app bar" ─────────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: VelocityColors.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _close,
                      icon: const Icon(Icons.close),
                      tooltip: 'إغلاق',
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'استلام بضاعة جديدة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              // ── Body (shared with the full-screen variant) ──────────────
              Expanded(
                child: GoodsReceivingBody(
                  key: _bodyKey,
                  showInnerFooter: true,
                  onCancel: _close,
                  onSuccess: (msg) {
                    Navigator.of(context).pop();
                    widget.onSuccess?.call(msg);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
