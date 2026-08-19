import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/features/auth/presentation/auth_notifier.dart';

class VelocitySideNav extends ConsumerWidget {
  const VelocitySideNav({super.key});

  static const _navItems = <_NavItem>[
    _NavItem(icon: Icons.dashboard, label: 'الرئيسية', route: '/dashboard'),
    _NavItem(icon: Icons.inventory_2, label: 'المنتجات', route: '/products'),
    _NavItem(icon: Icons.inventory, label: 'المخزون', route: '/inventory'),
    _NavItem(icon: Icons.bar_chart, label: 'التقارير', route: '/reports'),
    _NavItem(icon: Icons.settings, label: 'الإعدادات', route: '/settings'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final activeIndex = _selectedIndex(location);

    return Container(
      width: 256,
      color: VelocityColors.primaryContainer,
      child: Column(
        children: [
          const _SideNavHeader(),
          const SizedBox(height: 24),
          ...List.generate(_navItems.length, (i) {
            return _SideNavItem(
              icon: _navItems[i].icon,
              label: _navItems[i].label,
              isActive: activeIndex == i,
              onTap: () => _onNavigate(context, i),
            );
          }),
          const Spacer(),
          const Divider(color: VelocityColors.onPrimaryContainer, height: 1),
          const SizedBox(height: 8),
          _LogoutButton(
            onTap: () {
              ref.read(authProvider.notifier).demoteToCashier().then((_) {
                if (context.mounted) context.go('/pos');
              });
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  int _selectedIndex(String location) {
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/inventory')) return 2;
    if (location.startsWith('/reports')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  void _onNavigate(BuildContext context, int index) {
    final route = _navItems[index].route;
    context.go(route);
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
  });
}

class _SideNavHeader extends StatelessWidget {
  const _SideNavHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Row(
        children: [
          // Hard-clamp the logo to 40×40 so its natural size can't squeeze
          // the title (which was overflowing / rendering vertically).
          SizedBox(
            width: 40,
            height: 40,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(VelocityDims.borderRadiusXl),
              child: Image.asset(
                'assets/logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: VelocityColors.primaryContainer,
                  child: const Icon(
                    Icons.storefront,
                    color: VelocityColors.onPrimary,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MarketPOS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(
                    color: VelocityColors.onPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
                Text(
                  'مدير النظام',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(
                    color: VelocityColors.onPrimaryContainer,
                    fontSize: 12,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SideNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: isActive
                ? VelocityColors.secondaryContainer
                : Colors.transparent,
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                // Inactive items sit on the dark nav background — use plain
                // white for maximum clarity (the muted onPrimaryContainer
                // read too faint against the dark navy).
                color: isActive
                    ? VelocityColors.onSecondaryContainer
                    : VelocityColors.onPrimary,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? VelocityColors.onSecondaryContainer
                      : VelocityColors.onPrimary,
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

class _LogoutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VelocityDims.borderRadiusFull),
          ),
          // Dark-background nav → use the light-on-dark error red, not the
          // light-surface `error` (which reads with very low contrast here).
          child: const Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 22,
                color: VelocityColors.errorOnDark,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'قفل الإدارة والعودة للكاشير',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: VelocityColors.errorOnDark,
                    fontFamily: 'NotoSansArabic',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
