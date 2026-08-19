import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/constants/app_constants.dart';
import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/widgets/velocity_top_bar.dart';
import 'package:pos_supermarket/features/expiry/presentation/expiry_screen.dart';
import 'package:pos_supermarket/features/inventory/providers/inventory_dashboard_providers.dart';
import 'package:pos_supermarket/features/inventory/tabs/receiving_orders_tab.dart';
import 'package:pos_supermarket/features/inventory/tabs/stocktake_tab.dart';
import 'package:pos_supermarket/features/inventory/widgets/inventory_panel.dart';

/// Tabs in the unified inventory screen. Mapped to the `?tab=` query param
/// so other screens can deep-link (e.g. dashboard "صلاحية" alert).
enum InventoryTab {
  board('board', 'لوحة المخزون', Icons.dashboard_customize),
  receiving('receiving', 'اذونات الاستلام', Icons.move_to_inbox_outlined),
  expiry('expiry', 'صلاحية', Icons.event_busy),
  stocktake('stocktake', 'جرد', Icons.fact_check_outlined);

  final String slug;
  final String label;
  final IconData icon;
  const InventoryTab(this.slug, this.label, this.icon);

  static InventoryTab fromSlug(String? slug) {
    for (final t in values) {
      if (t.slug == slug) return t;
    }
    return InventoryTab.board;
  }
}

class InventoryScreen extends ConsumerStatefulWidget {
  /// Initial tab — picked from `?tab=` route param by the router.
  final InventoryTab initialTab;

  const InventoryScreen({super.key, this.initialTab = InventoryTab.board});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: InventoryTab.values.length,
      vsync: this,
      initialIndex: widget.initialTab.index,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void didUpdateWidget(InventoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabController.animateTo(widget.initialTab.index);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VelocityColors.surface,
      body: Column(
        children: [
          VelocityTopBar(
            title: 'إدارة المخزون',
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: InventoryTab.values.length,
                  itemBuilder: (_, i) {
                    final tab = InventoryTab.values[i];
                    return _InventoryTabItem(
                      label: tab.label,
                      icon: tab.icon,
                      isActive: _tabController.index == i,
                      onTap: () => _tabController.animateTo(i),
                    );
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                _BoardTab(),
                ReceivingOrdersTab(),
                _ExpiryTab(),
                StocktakeTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryTabItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  const _InventoryTabItem({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? VelocityColors.secondary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: VelocityColors.onPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: VelocityColors.onPrimary,
                  fontFamily: 'NotoSansArabic',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Tab 1: Board (dual grid) ────────────────────────────────────────────────

class _BoardTab extends ConsumerWidget {
  const _BoardTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final barcode = ref.watch(inventoryBarcodeSearchProvider);
    return Column(
      children: [
        Container(
          color: VelocityColors.surface,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: TextField(
            onChanged: (v) =>
                ref.read(inventoryBarcodeSearchProvider.notifier).state = v,
            decoration: InputDecoration(
              hintText: 'بحث بالاسم أو امسح الباركود...',
              hintStyle: TextStyle(
                fontFamily: 'NotoSansArabic',
                color: VelocityColors.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                Icons.qr_code_scanner,
                color: VelocityColors.secondary,
              ),
              suffixIcon: barcode.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () =>
                          ref
                                  .read(inventoryBarcodeSearchProvider.notifier)
                                  .state =
                              '',
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              filled: true,
              fillColor: VelocityColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            textInputAction: TextInputAction.search,
            autofocus: false,
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InventoryPanel(
                  location: AppConstants.supermarketLocation,
                  title: 'السوبر ماركت',
                  titleIcon: Icons.storefront_outlined,
                ),
              ),
              Container(width: 2, color: Colors.black),
              Expanded(
                child: InventoryPanel(
                  location: AppConstants.stockroomLocation,
                  title: 'المخزن',
                  titleIcon: Icons.warehouse_outlined,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Expiry tab (embeds standalone screen) ───────────────────────────────────

class _ExpiryTab extends StatelessWidget {
  const _ExpiryTab();

  @override
  Widget build(BuildContext context) => const ExpiryScreen();
}
