import 'package:go_router/go_router.dart';

import '../models/inventory_item.dart';
import '../providers/auth_provider.dart';
import '../screens/accounts_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/delivery_screen.dart';
import '../screens/forgot_password_screen.dart';
import '../screens/godown_detail_screen.dart';
import '../screens/godown_form_screen.dart';
import '../screens/godown_list_screen.dart';
import '../screens/inventory_form_screen.dart';
import '../screens/inward_screen.dart';
import '../screens/login_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/profits_screen.dart';
import '../screens/purchases_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/staff_create_screen.dart';
import '../screens/staff_list_screen.dart';
import '../screens/stock_overview_screen.dart';
import '../screens/transfers_screen.dart';

GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    refreshListenable: auth,
    initialLocation: '/splash',
    redirect: (context, state) {
      final checking = auth.status == AuthStatus.checking;
      final loggedIn = auth.status == AuthStatus.authenticated;
      final loc = state.matchedLocation;

      if (checking) return loc == '/splash' ? null : '/splash';
      if (!loggedIn) {
        return (loc == '/login' || loc == '/forgot-password') ? null : '/login';
      }

      if ((loc == '/staff' || loc.startsWith('/staff/') || loc == '/accounts') && !auth.canManage) {
        return '/dashboard';
      }
      if (loc == '/profits' && !auth.isOwner) {
        return '/dashboard';
      }
      if (loc == '/splash' || loc == '/login' || loc == '/') {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashScreen()),
      GoRoute(path: '/login', builder: (c, s) => const LoginScreen()),
      GoRoute(path: '/forgot-password', builder: (c, s) => const ForgotPasswordScreen()),
      GoRoute(path: '/dashboard', builder: (c, s) => const DashboardScreen()),
      GoRoute(path: '/stock', builder: (c, s) => const StockOverviewScreen()),
      GoRoute(path: '/inward', builder: (c, s) => const InwardScreen()),
      GoRoute(path: '/orders', builder: (c, s) => const OrdersScreen()),
      GoRoute(path: '/transfers', builder: (c, s) => const TransfersScreen()),
      GoRoute(path: '/delivery', builder: (c, s) => const DeliveryScreen()),
      GoRoute(path: '/purchases', builder: (c, s) => const PurchasesScreen()),
      GoRoute(path: '/profits', builder: (c, s) => const ProfitsScreen()),
      GoRoute(path: '/accounts', builder: (c, s) => const AccountsScreen()),
      GoRoute(path: '/staff', builder: (c, s) => const StaffListScreen()),
      GoRoute(path: '/staff/new', builder: (c, s) => const StaffCreateScreen()),
      GoRoute(path: '/godowns', builder: (c, s) => const GodownListScreen()),
      GoRoute(path: '/godowns/new', builder: (c, s) => const GodownFormScreen()),
      GoRoute(
        path: '/godowns/:id',
        builder: (c, s) => GodownDetailScreen(godownId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/godowns/:id/edit',
        builder: (c, s) => GodownFormScreen(godownId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/godowns/:gid/inventory/new',
        builder: (c, s) => InventoryFormScreen(godownId: s.pathParameters['gid']!),
      ),
      GoRoute(
        path: '/godowns/:gid/inventory/:iid/edit',
        builder: (c, s) => InventoryFormScreen(
          godownId: s.pathParameters['gid']!,
          existing: s.extra is InventoryItem ? s.extra as InventoryItem : null,
        ),
      ),
    ],
  );
}
