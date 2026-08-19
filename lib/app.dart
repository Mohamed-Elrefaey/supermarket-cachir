import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/velocity_theme.dart';
import 'core/widgets/velocity_side_nav.dart';
import 'features/auth/presentation/auth_notifier.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/inventory/presentation/inventory_screen.dart'
    show InventoryScreen, InventoryTab;
import 'features/pos/presentation/pos_screen.dart';
import 'features/pos/presentation/pos_theme_provider.dart';
import 'features/products/presentation/product_list_screen.dart';
import 'features/products/presentation/add_product_screen.dart';
import 'features/products/presentation/edit_product_screen.dart';
import 'features/goods_receiving/presentation/goods_receipt_list_screen.dart';
import 'features/goods_receiving/presentation/add_goods_receipt_screen.dart';
import 'features/goods_receiving/presentation/goods_receipt_detail_screen.dart';
import 'features/suppliers/presentation/supplier_list_screen.dart';
import 'features/suppliers/presentation/add_supplier_screen.dart';
import 'features/transfers/presentation/transfer_list_screen.dart';
import 'features/transfers/presentation/add_transfer_screen.dart';
import 'features/transfers/presentation/transfer_detail_screen.dart';
import 'features/expiry/presentation/expiry_screen.dart';
import 'features/stocktake/presentation/stocktake_list_screen.dart';
import 'features/stocktake/presentation/add_stocktake_screen.dart';
import 'features/reports/presentation/reports_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'l10n/app_localizations.dart';

final _authCounter = ValueNotifier(0);

/// App-level messenger so a SnackBar (e.g. the PIN-reset reminder) survives a
/// route change that happens immediately after it's shown.
final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

final _router = GoRouter(
  refreshListenable: _authCounter,
  initialLocation: '/pos',
  redirect: (context, state) {
    // No login screen: the app always runs as cashier and the admin PIN gate
    // (AdminPinDialog) elevates to owner. The guard below only protects the
    // admin routes — if somehow not elevated, bounce back to the POS screen.
    final container = ProviderScope.containerOf(context, listen: false);
    final auth = container.read(authProvider);
    final isOwner = auth.isOwner;
    final uri = state.uri.toString();

    if (!isOwner) {
      const ownerPaths = [
        '/dashboard',
        '/products',
        '/inventory',
        '/expiry',
        '/reports',
        '/shifts',
        '/settings',
        '/goods-receiving',
        '/suppliers',
        '/transfers',
      ];
      if (ownerPaths.any((p) => uri == p || uri.startsWith('$p/'))) {
        return '/pos';
      }
    }
    return null;
  },
  routes: [
    ShellRoute(
      builder: (_, __, child) => _ownerShell(child),
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (_, __) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/products',
          builder: (_, __) => const ProductListScreen(),
          routes: [
            GoRoute(path: 'add', builder: (_, __) => const AddProductScreen()),
            GoRoute(
              path: 'edit/:id',
              builder: (_, state) =>
                  EditProductScreen(id: int.parse(state.pathParameters['id']!)),
            ),
          ],
        ),
        GoRoute(
          path: '/inventory',
          builder: (_, state) => InventoryScreen(
            initialTab: InventoryTab.fromSlug(state.uri.queryParameters['tab']),
          ),
          routes: [
            GoRoute(
              path: 'stocktake',
              builder: (_, __) => const StocktakeListScreen(),
              routes: [
                GoRoute(
                  path: 'add',
                  builder: (_, __) => const AddStocktakeScreen(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(path: '/expiry', builder: (_, __) => const ExpiryScreen()),
        GoRoute(path: '/reports', builder: (_, __) => const ReportsScreen()),
        GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
        GoRoute(
          path: '/goods-receiving',
          builder: (_, __) => const GoodsReceiptListScreen(),
          routes: [
            GoRoute(
              path: 'add',
              builder: (_, __) => const AddGoodsReceiptScreen(),
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => GoodsReceiptDetailScreen(
                id: int.parse(state.pathParameters['id']!),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/transfers',
          builder: (_, __) => const TransferListScreen(),
          routes: [
            GoRoute(path: 'add', builder: (_, __) => const AddTransferScreen()),
            GoRoute(
              path: ':id',
              builder: (_, state) => TransferDetailScreen(
                id: int.parse(state.pathParameters['id']!),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/suppliers',
          builder: (_, __) => const SupplierListScreen(),
          routes: [
            GoRoute(path: 'add', builder: (_, __) => const AddSupplierScreen()),
          ],
        ),
      ],
    ),
    GoRoute(path: '/pos', builder: (_, __) => const PosScreen()),
  ],
);

class SuperPOSApp extends ConsumerWidget {
  const SuperPOSApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(appDarkModeProvider);
    VelocityColors.setDarkMode(isDarkMode);
    ref.listen(authProvider, (prev, next) {
      if (prev?.user?.id != next.user?.id) {
        _authCounter.value++;
      }
    });

    return MaterialApp.router(
      title: 'MarketPOS',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootMessengerKey,
      routerConfig: _router,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}

Widget _ownerShell(Widget child) {
  return _AdminInactivityShell(
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Row(
          children: [
            const VelocitySideNav(),
            Container(width: 1, color: VelocityColors.outlineVariant),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

/// Auto-locks the admin panel after 5 minutes with no pointer/keyboard
/// activity, demoting back to the cashier POS screen. Any interaction
/// resets the timer.
class _AdminInactivityShell extends ConsumerStatefulWidget {
  final Widget child;
  const _AdminInactivityShell({required this.child});

  @override
  ConsumerState<_AdminInactivityShell> createState() =>
      _AdminInactivityShellState();
}

class _AdminInactivityShellState extends ConsumerState<_AdminInactivityShell> {
  static const _timeout = Duration(minutes: 5);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _resetTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetTimer() {
    _timer?.cancel();
    _timer = Timer(_timeout, _lock);
  }

  void _lock() {
    final auth = ref.read(authProvider);
    if (!auth.isOwner) return;
    ref.read(authProvider.notifier).demoteToCashier().then((_) {
      if (mounted) context.go('/pos');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetTimer(),
      onPointerSignal: (_) => _resetTimer(),
      onPointerMove: (_) => _resetTimer(),
      child: Focus(
        onKeyEvent: (_, __) {
          _resetTimer();
          return KeyEventResult.ignored;
        },
        child: widget.child,
      ),
    );
  }
}
