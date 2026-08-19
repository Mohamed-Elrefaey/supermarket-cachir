import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:pos_supermarket/data/services/backup_service.dart';

/// JSON backup / restore: "نسخ احتياطي" writes a .json snapshot the user picks
/// where to save; "استعادة" reads a .json file and replaces all data.
class BackupRestoreSection extends ConsumerStatefulWidget {
  const BackupRestoreSection({super.key});

  @override
  ConsumerState<BackupRestoreSection> createState() =>
      _BackupRestoreSectionState();
}

class _BackupRestoreSectionState extends ConsumerState<BackupRestoreSection> {
  bool _busy = false;

  void _snack(String msg, Color bg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));
  }

  Future<void> _backupNow() async {
    setState(() => _busy = true);
    try {
      final json = await ref.read(backupServiceProvider).buildJsonBackup();
      final stamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ النسخة الاحتياطية',
        fileName: 'SuperCachir_backup_$stamp.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (path == null) return; // user cancelled
      final finalPath = path.toLowerCase().endsWith('.json')
          ? path
          : '$path.json';
      await File(finalPath).writeAsString(json);
      _snack(
        '✓ تم حفظ النسخة الاحتياطية:\n$finalPath',
        const Color(0xFF16A34A),
      );
    } catch (e) {
      _snack('فشل حفظ النسخة: $e', const Color(0xFFEF4444));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFlow() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706)),
            SizedBox(width: 8),
            Text('تحذير هام'),
          ],
        ),
        content: const Text(
          'استعادة نسخة احتياطية ستستبدل جميع البيانات الحالية (المنتجات، '
          'المخزون، الفواتير، الورديات، وكل شيء) بالبيانات الموجودة في ملف '
          'JSON المحدد.\n\nهل تريد المتابعة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('اختيار ملف والاستعادة'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      dialogTitle: 'اختر ملف النسخة الاحتياطية (JSON)',
    );
    if (picked == null || picked.files.single.path == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final jsonStr = await File(picked.files.single.path!).readAsString();
      final error = await ref
          .read(backupServiceProvider)
          .restoreFromJsonString(jsonStr);
      if (!mounted) return;
      if (error != null) {
        _snack(error, const Color(0xFFEF4444));
        return;
      }
      await _showRestartDialog();
    } catch (e) {
      _snack('فشل قراءة الملف: $e', const Color(0xFFEF4444));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showRestartDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('تمت الاستعادة بنجاح'),
        content: const Text(
          '✓ تمت استعادة البيانات. يجب إعادة تشغيل البرنامج لعرض كل البيانات '
          'المستعادة بشكل صحيح.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('لاحقاً'),
          ),
          ElevatedButton(
            onPressed: () => exit(0),
            child: const Text('إغلاق الآن'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.save_outlined, size: 20, color: Color(0xFF1A2035)),
              SizedBox(width: 8),
              Text(
                'النسخ الاحتياطي (ملف JSON)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'النسخ الاحتياطي يحفظ كل بياناتك في ملف JSON على جهازك تختار مكانه. '
            'للاستعادة، اختر ملف JSON الذي حفظته سابقاً.',
            style: TextStyle(
              fontSize: 12,
              color: VelocityColors.onSurfaceVariant,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _backupNow,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('نسخ احتياطي (حفظ JSON)'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : _restoreFlow,
                icon: const Icon(Icons.upload_file, size: 18),
                label: const Text('استعادة من ملف JSON'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB91C1C),
                ),
              ),
              if (_busy) ...[
                const SizedBox(width: 12),
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'ملاحظة: البرنامج يحفظ أيضاً نسخة احتياطية تلقائية داخلية عند كل '
            'تشغيل كإجراء أمان إضافي.',
            style: TextStyle(
              fontSize: 11,
              color: VelocityColors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
