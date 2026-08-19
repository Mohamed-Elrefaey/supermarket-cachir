import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';

/// Settings card to change the admin PIN.
class ChangePinSection extends ConsumerWidget {
  const ChangePinSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changedAt = ref.watch(adminPinChangedAtProvider);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lock_outline,
                size: 20,
                color: Color(0xFF1A2035),
              ),
              const SizedBox(width: 8),
              const Text(
                'رمز PIN الإداري',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Row(
                children: List.generate(
                  4,
                  (_) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF1A2035),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            changedAt.maybeWhen(
              data: (d) => d == null
                  ? 'لم يتم تغيير الرمز بعد (الرمز الافتراضي 0000)'
                  : 'آخر تغيير: ${DateFormat('d/M/yyyy', 'ar').format(d)}',
              orElse: () => '',
            ),
            style: TextStyle(
              fontSize: 12,
              color: VelocityColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _openChangeDialog(context, ref),
              icon: const Icon(Icons.password, size: 18),
              label: const Text('تغيير رمز PIN'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openChangeDialog(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePinDialog(),
    );
    if (ok == true && context.mounted) {
      ref.invalidate(adminPinChangedAtProvider);
      ref.invalidate(adminPinLengthProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم تغيير رمز PIN بنجاح'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }
}

class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog();

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref
        .read(authProvider.notifier)
        .changeAdminPin(
          current: _currentCtrl.text.trim(),
          newPin: _newCtrl.text.trim(),
          confirm: _confirmCtrl.text.trim(),
        );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final weak = _newCtrl.text.trim() == '0000';
    return AlertDialog(
      title: const Text('تغيير رمز PIN الإداري'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _pinField('الرمز الحالي', _currentCtrl),
            const SizedBox(height: 12),
            _pinField(
              'الرمز الجديد (4–6 أرقام)',
              _newCtrl,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 12),
            _pinField('تأكيد الرمز الجديد', _confirmCtrl),
            if (weak) ...[
              const SizedBox(height: 8),
              const Text(
                'يُنصح باختيار رمز أقوى من 0000',
                style: TextStyle(fontSize: 12, color: Color(0xFFD97706)),
              ),
            ],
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
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('حفظ الرمز الجديد'),
        ),
      ],
    );
  }

  Widget _pinField(
    String label,
    TextEditingController ctrl, {
    VoidCallback? onChanged,
  }) {
    return TextField(
      controller: ctrl,
      obscureText: true,
      maxLength: 6,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20, letterSpacing: 6),
      onChanged: (_) => onChanged?.call(),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
