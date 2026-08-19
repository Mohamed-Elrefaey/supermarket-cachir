import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/time_utils.dart';
import 'package:pos_supermarket/core/widgets/velocity_top_bar.dart';
import 'package:pos_supermarket/core/printing/receipt_printer.dart';
import 'package:pos_supermarket/data/db/database.dart';
import 'package:pos_supermarket/data/db/providers.dart';
import 'package:pos_supermarket/data/services/printer_service.dart';
import 'package:pos_supermarket/features/dashboard/presentation/dashboard_provider.dart';
import 'package:pos_supermarket/features/expiry/presentation/expiry_provider.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/settings/widgets/backup_restore_section.dart';
import 'package:pos_supermarket/features/settings/widgets/change_pin_section.dart';
import 'settings_notifier.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final printersAsync = ref.watch(availablePrintersProvider);

    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: ListView(
        padding: const EdgeInsets.all(0),
        children: [
          const VelocityTopBar(title: 'الإعدادات'),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: Center(
              child: SizedBox(
                width: 896,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionTitle(title: 'تنبيهات المخزون'),
                    const SizedBox(height: 16),
                    _GlassCard(
                      child: _ToggleField(
                        label: 'تنبيهات نقص الكمية',
                        subtitle:
                            'عند التفعيل: يحذّرك النظام إذا كانت كمية المنتج صفر '
                            'في الماركت عند البيع (تحويل من المخزن أو تأكيد '
                            'الإضافة). عند الإيقاف: يتم البيع مباشرةً بدون أي '
                            'تحذير ويُخصم من المخزن تلقائياً.',
                        value: settings.stockWarningsEnabled,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .update(
                              'stock_warnings_enabled',
                              v ? 'true' : 'false',
                            ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'التاريخ والوقت'),
                    const SizedBox(height: 16),
                    const _GlassCard(child: _ManualDateSection()),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'بيانات المتجر'),
                    const SizedBox(height: 16),
                    _GlassCard(
                      child: _LogoField(
                        logoPath: settings.storeLogo,
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('store_logo', v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlassCard(
                      child: _SettingField(
                        label: 'اسم المتجر',
                        value: settings.storeName,
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('store_name', v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlassCard(
                      child: _SettingField(
                        label: 'عنوان المتجر',
                        value: settings.storeAddress,
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('store_address', v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlassCard(
                      child: _SettingField(
                        label: 'هاتف المتجر',
                        value: settings.storePhone,
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('store_phone', v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlassCard(
                      child: _SettingField(
                        label: 'السجل التجاري',
                        value: settings.commercialRegistration,
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('commercial_registration', v),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'إعدادات الطباعة'),
                    const SizedBox(height: 16),
                    _GlassCard(
                      child: _PrinterCard(
                        title: 'طابعة الفواتير',
                        selectedPrinter: settings.printerPort,
                        printersAsync: printersAsync,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('printer_port', v ?? ''),
                        onTest: () => _testPrinter(
                          ref,
                          context,
                          settings.printerPort,
                          'طابعة الفواتير',
                        ),
                        onRefresh: () =>
                            ref.invalidate(availablePrintersProvider),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _GlassCard(
                      child: _PrinterCard(
                        title: 'طابعة الليبل',
                        selectedPrinter: settings.labelPrinter,
                        printersAsync: printersAsync,
                        onChanged: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('label_printer', v ?? ''),
                        onTest: () => _testPrinter(
                          ref,
                          context,
                          settings.labelPrinter,
                          'طابعة الليبل',
                        ),
                        onRefresh: () =>
                            ref.invalidate(availablePrintersProvider),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'الإعدادات الإقليمية'),
                    const SizedBox(height: 16),
                    _GlassCard(
                      child: _SettingField(
                        label: 'العملة الافتراضية',
                        value: 'الجنيه المصري (EGP)',
                        onSave: (v) => ref
                            .read(settingsProvider.notifier)
                            .update('currency', v),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'الأمان'),
                    const SizedBox(height: 16),
                    const _GlassCard(child: ChangePinSection()),
                    const SizedBox(height: 32),
                    _SectionTitle(title: 'النسخ الاحتياطي'),
                    const SizedBox(height: 16),
                    const _GlassCard(child: BackupRestoreSection()),
                    const SizedBox(height: 40),
                    _SectionTitle(title: 'إدارة النظام'),
                    const SizedBox(height: 16),
                    _GlassCard(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'إعادة ضبط البرنامج',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: VelocityColors.error,
                                fontFamily: 'NotoSansArabic',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'سيتم حذف جميع البيانات (الفواتير، المنتجات، المرتجعات، الأرصدة) وإعادة تعيين التطبيق إلى حالته الأولى.',
                              style: TextStyle(
                                fontSize: 14,
                                color: VelocityColors.onSurfaceVariant,
                                fontFamily: 'NotoSansArabic',
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton.icon(
                                icon: const Icon(
                                  Icons.restart_alt,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  'إعادة ضبط',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'NotoSansArabic',
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: VelocityColors.error,
                                  foregroundColor: VelocityColors.onError,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _confirmReset(context, ref),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'تأكيد إعادة الضبط',
          style: TextStyle(fontFamily: 'NotoSansArabic'),
        ),
        content: const Text(
          'هل أنت متأكد؟ سيتم حذف جميع البيانات بشكل نهائي ولا يمكن استرجاعها.',
          style: TextStyle(fontFamily: 'NotoSansArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'إلغاء',
              style: TextStyle(fontFamily: 'NotoSansArabic'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'تأكيد الحذف',
              style: TextStyle(
                fontFamily: 'NotoSansArabic',
                color: Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _resetApp(context, ref);
    }
  }

  static Future<void> _resetApp(BuildContext context, WidgetRef ref) async {
    try {
      final db = ref.read(databaseProvider);
      await db.close();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/superpos.db');
      if (await file.exists()) {
        await file.delete();
      }
      ref.invalidate(databaseProvider);
      if (context.mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text(
              'تمت إعادة الضبط',
              style: TextStyle(fontFamily: 'NotoSansArabic'),
            ),
            content: const Text(
              'تم حذف جميع البيانات بنجاح. سيتم إغلاق التطبيق الآن.',
              style: TextStyle(fontFamily: 'NotoSansArabic'),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  exit(0);
                },
                child: const Text(
                  'حسناً',
                  style: TextStyle(fontFamily: 'NotoSansArabic'),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: VelocityColors.onSurface,
        fontFamily: 'NotoSansArabic',
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VelocityColors.surfaceContainerLowest.withAlpha(230),
        borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
        border: Border.all(color: VelocityColors.outlineVariant.withAlpha(100)),
      ),
      child: child,
    );
  }
}

class _PrinterCard extends StatelessWidget {
  final String title;
  final String selectedPrinter;
  final AsyncValue<List<String>> printersAsync;
  final void Function(String?) onChanged;
  final VoidCallback? onTest;
  final VoidCallback onRefresh;

  const _PrinterCard({
    required this.title,
    required this.selectedPrinter,
    required this.printersAsync,
    required this.onChanged,
    required this.onRefresh,
    this.onTest,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onSurface,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 12),
          printersAsync.when(
            data: (printers) => DropdownButtonFormField<String>(
              value: printers.contains(selectedPrinter)
                  ? selectedPrinter
                  : null,
              decoration: InputDecoration(
                hintText: 'اختر طابعة',
                hintStyle: TextStyle(
                  color: VelocityColors.onSurfaceVariant,
                  fontFamily: 'NotoSansArabic',
                ),
                filled: true,
                fillColor: VelocityColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: VelocityColors.secondary),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text(
                    '(بدون طابعة)',
                    style: TextStyle(fontFamily: 'NotoSansArabic'),
                  ),
                ),
                ...printers.map(
                  (p) => DropdownMenuItem(
                    value: p,
                    child: Text(
                      p,
                      style: const TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                  ),
                ),
              ],
              onChanged: onChanged,
            ),
            loading: () => const Text(
              'جاري البحث عن الطابعات...',
              style: TextStyle(fontFamily: 'NotoSansArabic'),
            ),
            error: (e, _) => Text(
              'خطأ: $e',
              style: const TextStyle(fontFamily: 'NotoSansArabic'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text(
                    'تحديث',
                    style: TextStyle(fontFamily: 'NotoSansArabic'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VelocityColors.secondary,
                    side: BorderSide(color: VelocityColors.secondary),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              if (onTest != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onTest,
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text(
                      'اختبار',
                      style: TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VelocityColors.secondary,
                      side: BorderSide(color: VelocityColors.secondary),
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingField extends StatefulWidget {
  final String label;
  final String value;
  final void Function(String) onSave;

  const _SettingField({
    required this.label,
    required this.value,
    required this.onSave,
  });

  @override
  State<_SettingField> createState() => _SettingFieldState();
}

class _SettingFieldState extends State<_SettingField> {
  late TextEditingController _controller;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_SettingField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !_isEditing) {
      _controller.text = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: 4),
                _isEditing
                    ? TextField(
                        controller: _controller,
                        autofocus: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: VelocityColors.secondary,
                            ),
                          ),
                          filled: true,
                          fillColor: VelocityColors.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      )
                    : Text(
                        _controller.text.isEmpty ? '(فارغ)' : _controller.text,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: VelocityColors.onSurface,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (_isEditing) ...[
            GestureDetector(
              onTap: () {
                widget.onSave(_controller.text);
                setState(() => _isEditing = false);
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: VelocityColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.check,
                  size: 18,
                  color: VelocityColors.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                _controller.text = widget.value;
                setState(() => _isEditing = false);
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: VelocityColors.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.close, size: 18, color: VelocityColors.error),
              ),
            ),
          ] else
            GestureDetector(
              onTap: () => setState(() => _isEditing = true),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerHighest.withAlpha(100),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.edit,
                  size: 18,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ManualDateSection extends ConsumerWidget {
  const _ManualDateSection();

  static String _fmt(DateTime d) =>
      '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}'
      '  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    DateTime initial,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    final chosen = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
    );
    await ref.read(settingsProvider.notifier).setManualDate(chosen);
    _refreshDateConsumers(ref);
  }

  void _refreshDateConsumers(WidgetRef ref) {
    // Force date-driven screens to recompute "now".
    ref.invalidate(expiryProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(nearExpiryProductIdsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final enabled = settings.manualDateEnabled;
    final effective = TimeUtils.egyptNow();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'استخدام تاريخ ووقت يدوي',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurface,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
              Switch(
                value: enabled,
                activeColor: VelocityColors.secondary,
                onChanged: (v) async {
                  if (v) {
                    await _pick(context, ref, TimeUtils.egyptNow());
                  } else {
                    await ref
                        .read(settingsProvider.notifier)
                        .setManualDate(null);
                    _refreshDateConsumers(ref);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            enabled
                ? 'البرنامج يستخدم هذا التاريخ (يتقدّم مع الوقت). لا يؤثر على ساعة الويندوز.'
                : 'البرنامج يستخدم تاريخ ووقت الجهاز. فعّل الخيار لتحديد تاريخ يدوي.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.access_time,
                size: 18,
                color: VelocityColors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                'الوقت الحالي في النظام: ${_fmt(effective)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurface,
                  fontFamily: 'IBM Plex Mono',
                ),
              ),
              const Spacer(),
              if (enabled)
                TextButton.icon(
                  onPressed: () => _pick(context, ref, effective),
                  icon: const Icon(Icons.edit_calendar, size: 18),
                  label: const Text('تغيير'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToggleField extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleField({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurface,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: VelocityColors.secondary,
          ),
        ],
      ),
    );
  }
}

class _LogoField extends StatefulWidget {
  final String logoPath;
  final void Function(String) onSave;

  const _LogoField({required this.logoPath, required this.onSave});

  @override
  State<_LogoField> createState() => _LogoFieldState();
}

class _LogoFieldState extends State<_LogoField> {
  bool _busy = false;

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    final path = result?.files.single.path;
    if (path == null) return;

    setState(() => _busy = true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ext = p.extension(path);
      // Unique filename each time so the new logo path differs from the old —
      // this guarantees the receipt and POS watermarks refresh (no stale image
      // cache) — and clean up the previous logo file.
      final destPath = p.join(
        dir.path,
        'store_logo_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      await File(path).copy(destPath);
      final old = widget.logoPath;
      if (old.isNotEmpty && old != destPath) {
        try {
          final f = File(old);
          if (f.existsSync()) f.deleteSync();
        } catch (_) {}
      }
      widget.onSave(destPath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('فشل حفظ الشعار: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _removeLogo() => widget.onSave('');

  @override
  Widget build(BuildContext context) {
    final hasLogo =
        widget.logoPath.isNotEmpty && File(widget.logoPath).existsSync();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: VelocityColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: VelocityColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasLogo
                ? Image.file(File(widget.logoPath), fit: BoxFit.contain)
                : Icon(
                    Icons.storefront_outlined,
                    color: VelocityColors.onSurfaceVariant,
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'شعار المتجر',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'يظهر أعلى إيصال الطباعة',
                  style: TextStyle(
                    fontSize: 13,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (_busy)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else ...[
            GestureDetector(
              onTap: _pickLogo,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerHighest.withAlpha(100),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.upload_outlined,
                  size: 18,
                  color: VelocityColors.onSurfaceVariant,
                ),
              ),
            ),
            if (hasLogo) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _removeLogo,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: VelocityColors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: VelocityColors.error,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

Future<void> _testPrinter(
  WidgetRef ref,
  BuildContext context,
  String printerName,
  String label,
) async {
  if (printerName.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('الرجاء اختيار طابعة أولاً'),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }

  final settings = ref.read(settingsProvider);
  final printer = ref.read(receiptPrinterProvider);

  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('جاري اختبار $label...')));

  final receipt = ReceiptData(
    storeName: settings.storeName,
    storeAddress: settings.storeAddress.isNotEmpty
        ? settings.storeAddress
        : null,
    storePhone: settings.storePhone.isNotEmpty ? settings.storePhone : null,
    invoiceId: 0,
    lines: const [
      ReceiptLine(
        name: 'اختبار الطباعة',
        qtyUnits: 1,
        unitPrice: 100,
        lineTotal: 100,
      ),
    ],
    subtotal: 100,
    total: 100,
    paymentMethod: 'cash',
    createdAt: DateTime.now(),
  );

  final error = await printer.printReceiptAsImage(
    context,
    printerName,
    receipt,
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'تمت طباعة الاختبار بنجاح'),
        backgroundColor: error != null ? Colors.red : Colors.green,
      ),
    );
  }
}
