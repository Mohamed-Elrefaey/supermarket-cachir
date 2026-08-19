import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/money_utils.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart'
    show
        InventoryFilter,
        filterAndSort,
        globalSortProvider,
        inventoryBarcodeSearchProvider,
        locationInventoryRawProvider,
        nearExpiryProductIdsProvider;
import 'package:pos_supermarket/features/inventory/widgets/inventory_table.dart';

class InventoryPanel extends ConsumerStatefulWidget {
  final String location;
  final String title;
  final IconData titleIcon;

  const InventoryPanel({
    super.key,
    required this.location,
    required this.title,
    required this.titleIcon,
  });

  @override
  ConsumerState<InventoryPanel> createState() => _InventoryPanelState();
}

class _InventoryPanelState extends ConsumerState<InventoryPanel> {
  InventoryFilter _filter = InventoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final sort = ref.watch(globalSortProvider);
    // Search is driven solely by the main search bar at the top of the screen.
    final topQuery = ref.watch(inventoryBarcodeSearchProvider);
    final rawAsync = ref.watch(locationInventoryRawProvider(widget.location));
    final nearExpiryIds =
        ref.watch(nearExpiryProductIdsProvider).valueOrNull ?? const <int>{};

    return rawAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('خطأ في تحميل البيانات: $e')),
      data: (raw) {
        final items = filterAndSort(
          raw,
          query: topQuery,
          filter: _filter,
          sort: sort,
          nearExpiryIds: nearExpiryIds,
        );

        final totalValue = items.fold(0, (s, i) => s + i.stockValue);

        return Column(
          children: [
            _PanelHeader(
              title: widget.title,
              icon: widget.titleIcon,
              totalProducts: items.length,
              filter: _filter,
              onFilterChanged: (f) => setState(() => _filter = f),
            ),
            Expanded(
              child: items.isEmpty
                  ? const _EmptyState()
                  : InventoryTable(items: items, location: widget.location),
            ),
            _PanelFooter(totalProducts: items.length, totalValue: totalValue),
          ],
        );
      },
    );
  }
}

class _PanelHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final int totalProducts;
  final InventoryFilter filter;
  final ValueChanged<InventoryFilter> onFilterChanged;

  const _PanelHeader({
    required this.title,
    required this.icon,
    required this.totalProducts,
    required this.filter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VelocityColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: VelocityColors.secondary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onSurface,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: VelocityColors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '$totalProducts منتج',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.onSurfaceVariant,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'الكل',
                  selected: filter == InventoryFilter.all,
                  onTap: () => onFilterChanged(InventoryFilter.all),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'منخفض',
                  selected: filter == InventoryFilter.low,
                  color: VelocityColors.tertiaryFixedDim,
                  onTap: () => onFilterChanged(InventoryFilter.low),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'نفد',
                  selected: filter == InventoryFilter.outOfStock,
                  color: VelocityColors.error,
                  onTap: () => onFilterChanged(InventoryFilter.outOfStock),
                ),
                const SizedBox(width: 6),
                _FilterChip(
                  label: 'قارب الانتهاء',
                  selected: filter == InventoryFilter.nearExpiry,
                  color: VelocityColors.tertiaryFixedDim,
                  onTap: () => onFilterChanged(InventoryFilter.nearExpiry),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? VelocityColors.secondary;
    // tertiaryFixedDim is a light/medium orange — white text on it reads with
    // weak contrast, so it needs dark text like any light-surface chip.
    // secondary/error are genuinely dark, so white text is correct there.
    final activeTextColor = activeColor == VelocityColors.tertiaryFixedDim
        ? VelocityColors.onError
        : activeColor == VelocityColors.error
        ? VelocityColors.onError
        : VelocityColors.onSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? activeColor : VelocityColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : VelocityColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? activeTextColor : VelocityColors.onSurfaceVariant,
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ),
    );
  }
}

class _PanelFooter extends StatelessWidget {
  final int totalProducts;
  final int totalValue;

  const _PanelFooter({required this.totalProducts, required this.totalValue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: VelocityColors.surface,
        border: Border(top: BorderSide(color: VelocityColors.outlineVariant)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'إجمالي المنتجات: $totalProducts',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
          Text(
            'قيمة المخزون: ${MoneyUtils.formatInvoice(totalValue)} ج.م',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: VelocityColors.onSurface,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 64,
            color: VelocityColors.outlineVariant,
          ),
          SizedBox(height: 12),
          Text(
            'لا توجد منتجات مطابقة',
            style: TextStyle(
              fontSize: 15,
              color: VelocityColors.onSurfaceVariant,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ],
      ),
    );
  }
}
