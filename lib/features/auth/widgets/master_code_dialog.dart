import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter/services.dart';

import 'package:pos_supermarket/core/utils/master_recovery_code.dart';

import 'pin_reset_confirmation_dialog.dart';

/// Asks for the 9-digit master recovery code via a plain keyboard TextField
/// (masked). On a correct code it shows the reset-confirmation dialog; if that
/// completes the PIN reset, this dialog pops `true` so the caller (admin PIN
/// gate) can finish elevation + navigation.
///
/// No attempt limit (9 digits), but a short delay after a wrong code slows
/// manual guessing — this is master-recovery logic and is left intact.
class MasterCodeDialog extends StatefulWidget {
  const MasterCodeDialog({super.key});

  @override
  State<MasterCodeDialog> createState() => _MasterCodeDialogState();
}

class _MasterCodeDialogState extends State<MasterCodeDialog> {
  final _codeCtrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _checking = false; // true during the post-failure cooldown

  static final int _len = MasterRecoveryCode.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final code = _codeCtrl.text;
    if (code.length < _len) {
      setState(() => _error = 'أدخل رمز الاسترداد المكوّن من $_len أرقام');
      return;
    }

    if (!MasterRecoveryCode.verify(code)) {
      setState(() {
        _error = 'رمز الاسترداد غير صحيح';
        _checking = true;
        _codeCtrl.clear();
      });
      await Future<void>.delayed(const Duration(seconds: 3));
      if (mounted) {
        setState(() => _checking = false);
        _focus.requestFocus();
      }
      return;
    }

    final reset = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PinResetConfirmationDialog(),
    );
    if (!mounted) return;
    if (reset == true) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 360,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_reset, size: 40, color: Color(0xFF1A2035)),
              const SizedBox(height: 10),
              const Text(
                'استعادة الوصول',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'أدخل رمز الاسترداد الرئيسي',
                style: TextStyle(
                  fontSize: 13,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _codeCtrl,
                focusNode: _focus,
                autofocus: true,
                obscureText: true,
                obscuringCharacter: '●',
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: _len,
                enabled: !_checking,
                style: const TextStyle(fontSize: 22, letterSpacing: 6),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'رمز الاسترداد',
                  errorText: _error,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (_checking) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'يرجى الانتظار...',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocityColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: VelocityColors.warningContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'هذا الرمز يتم الحصول عليه من الدعم الفني أو من مستند '
                  'التفعيل المرفق مع البرنامج.',
                  style: TextStyle(
                    fontSize: 11,
                    color: VelocityColors.onWarningContainer,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _checking
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _checking ? null : _submit,
                      child: const Text('تأكيد'),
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
}
