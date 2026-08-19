import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/auth_notifier.dart';
import 'master_code_dialog.dart';

/// Modal PIN gate that protects access to the admin panel. Pops `true` when
/// the correct admin PIN is entered. Does NOT change the global session until
/// success — on success it elevates the session to owner.
///
/// Input is a plain keyboard TextField (masked) — no on-screen numpad, no
/// attempt limit, no lockout. Unlimited immediate retries.
class AdminPinDialog extends ConsumerStatefulWidget {
  /// Optional context line shown under the title (e.g. why the PIN is needed).
  final String? purpose;
  const AdminPinDialog({super.key, this.purpose});

  @override
  ConsumerState<AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends ConsumerState<AdminPinDialog> {
  final _pinCtrl = TextEditingController();
  final _focus = FocusNode();
  bool _checking = false;
  String? _error;

  static const int _maxLen = 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    final input = _pinCtrl.text;
    if (input.isEmpty) {
      setState(() => _error = 'يرجى إدخال رمز PIN');
      return;
    }
    setState(() => _checking = true);

    final error = await ref.read(authProvider.notifier).elevateToOwner(input);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    // Wrong PIN — clear and let the cashier retry immediately (no lockout).
    setState(() {
      _checking = false;
      _error = 'رمز PIN غير صحيح';
      _pinCtrl.clear();
    });
    _focus.requestFocus();
  }

  Future<void> _onForgotPin() async {
    final reset = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const MasterCodeDialog(),
    );
    if (reset == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 360,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 40,
                color: Color(0xFF1A2035),
              ),
              const SizedBox(height: 12),
              const Text(
                'أدخل رمز PIN الإداري',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              if (widget.purpose != null) ...[
                const SizedBox(height: 6),
                Text(
                  widget.purpose!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: VelocityColors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _pinCtrl,
                focusNode: _focus,
                autofocus: true,
                obscureText: true,
                obscuringCharacter: '●',
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: _maxLen,
                enabled: !_checking,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'PIN',
                  errorText: _error,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _checking ? null : _onForgotPin,
                child: const Text(
                  'نسيت رمز PIN؟',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF1D4ED8),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _checking
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _checking ? null : _submit,
                      child: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('تأكيد'),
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
