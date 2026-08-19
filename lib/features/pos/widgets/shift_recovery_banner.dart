import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';

import 'package:pos_supermarket/data/db/database.dart';

/// Full-screen prompt shown when the previous shift was auto-closed after a
/// crash/forced exit. The cashier either opens a new shift, or requests the
/// admin to resume the auto-closed one (PIN-gated).
class ShiftRecoveryBanner extends StatelessWidget {
  final Shift shift;
  final VoidCallback onStartNew;
  final VoidCallback onRequestResume;

  const ShiftRecoveryBanner({
    super.key,
    required this.shift,
    required this.onStartNew,
    required this.onRequestResume,
  });

  @override
  Widget build(BuildContext context) {
    final shiftLabel = '#${shift.shiftNumber ?? shift.id}';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 52,
                color: Color(0xFFD97706),
              ),
              const SizedBox(height: 12),
              const Text(
                'تم إغلاق الوردية السابقة تلقائياً',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(
                'حدث إغلاق غير متوقع للبرنامج وتم إغلاق الوردية رقم $shiftLabel'
                '${shift.cashierName.isNotEmpty ? ' (${shift.cashierName})' : ''}'
                ' تلقائياً.\n\n'
                'لاستكمال العمل على هذه الوردية، اطلب من المدير الدخول وتفعيل '
                '"استكمال الوردية". أو يمكنك فتح وردية جديدة مباشرة.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.7,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onStartNew,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('فتح وردية جديدة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onRequestResume,
                      icon: const Icon(Icons.lock_open, size: 18),
                      label: const Text('طلب استكمال (PIN)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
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
}
