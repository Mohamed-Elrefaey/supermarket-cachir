import 'package:flutter/material.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/app_theme.dart';
import 'product_notifier.dart';

/// Bottom sheet to pick an existing product category from a list, or add a
/// new one. Pops with the chosen category name (or null on cancel). A newly
/// added category persists once the product it's attached to is saved.
class CategoryPickerSheet extends ConsumerStatefulWidget {
  final String? selected;
  const CategoryPickerSheet({super.key, this.selected});

  @override
  ConsumerState<CategoryPickerSheet> createState() =>
      _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends ConsumerState<CategoryPickerSheet> {
  final _newCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _newCtrl.dispose();
    super.dispose();
  }

  void _addNew() {
    final name = _newCtrl.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(productCategoriesProvider);
    final all = categoriesAsync.maybeWhen(
      data: (c) => c,
      orElse: () => const <String>[],
    );
    final filtered = _search.isEmpty
        ? all
        : all
              .where((c) => c.toLowerCase().contains(_search.toLowerCase()))
              .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                'اختر الفئة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            const Divider(height: 1),
            // Search within existing categories
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'بحث في الفئات...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (v) => setState(() => _search = v.trim()),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد فئات بعد — أضف فئة جديدة',
                        style: TextStyle(
                          color: VelocityColors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = filtered[i];
                        final isSel = c == widget.selected;
                        return ListTile(
                          leading: Icon(
                            isSel
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: isSel
                                ? AppTheme.primaryGreen
                                : VelocityColors.onSurfaceVariant,
                          ),
                          title: Text(
                            c,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onTap: () => Navigator.of(context).pop(c),
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            // Add new category
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newCtrl,
                      decoration: InputDecoration(
                        hintText: 'فئة جديدة...',
                        prefixIcon: const Icon(Icons.add, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onSubmitted: (_) => _addNew(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _addNew,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('إضافة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 46),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the picker and returns the chosen category name (or null).
Future<String?> showCategoryPicker(BuildContext context, {String? selected}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => CategoryPickerSheet(selected: selected),
  );
}
