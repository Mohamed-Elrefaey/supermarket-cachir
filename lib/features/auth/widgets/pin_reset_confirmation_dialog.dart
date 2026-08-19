import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/app.dart' show rootMessengerKey;
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';

/// Shown after the master code is verified. Confirms the reset, sets the admin
/// PIN back to the documented default ('1234'), elevates the session, and pops
/// `true`. The reminder SnackBar is shown via the app-level messenger so it
/// survives the navigation to the dashboard.
class PinResetConfirmationDialog extends ConsumerStatefulWidget {
  const PinResetConfirmationDialog({super.key});

  @override
  ConsumerState<PinResetConfirmationDialog> createState() =>
      _PinResetConfirmationDialogState();
}

class _PinResetConfirmationDialogState
    extends ConsumerState<PinResetConfirmationDialog> {
  bool _saving = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref
        .read(authProvider.notifier)
        .resetAdminPinToDefault();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    rootMessengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text(
          '✓ تم إعادة تعيين رمز PIN إلى 1234. يُرجى تغييره من الإعدادات.',
        ),
        duration: Duration(seconds: 5),
        backgroundColor: Color(0xFFD97706),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.check_circle, color: Color(0xFF16A34A)),
          SizedBox(width: 8),
          Text('تم التحقق بنجاح'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'سيتم إعادة تعيين رمز PIN الإداري إلى:',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VelocityColors.outlineVariant),
            ),
            child: Text(
              '1 2 3 4',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
                color: VelocityColors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: VelocityColors.warningContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'يُرجى تغيير الرمز فوراً من الإعدادات بعد الدخول لضمان الأمان.',
              style: TextStyle(
                fontSize: 12,
                color: VelocityColors.onWarningContainer,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: _saving ? null : _confirm,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('تأكيد وتسجيل الدخول'),
        ),
      ],
    );
  }
}
