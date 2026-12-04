import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_service.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/products/products_screen.dart';
import '../../features/orders/orders_screen.dart';
import '../../features/orders/order_detail_screen.dart';
import '../../features/delivery/delivery_settings_screen.dart';
import '../../features/users/users_screen.dart';
import '../../features/users/user_detail_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/inventory/inventory_screen.dart';
import '../../features/variables/variables_screen.dart';
import '../../features/attributes/attributes_screen.dart';
import '../../features/cache/cache_screen.dart';
import '../../features/simple_pages/simple_pages.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: AuthController.instance,
  redirect: (context, state) {
    final auth = AuthController.instance;
    if (auth.isInitializing) return null;

    final loc = state.matchedLocation;
    final isPublic = loc == '/login' || loc == '/forgot-password';

    if (!auth.isAuthenticated && !isPublic) {
      return '/login';
    }
    if (auth.isAuthenticated && isPublic) {
      return '/';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordScreen()),
    ShellRoute(
      builder: (context, state, child) {
        if (AuthController.instance.isInitializing) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return AdminShell(currentPath: state.matchedLocation, child: child);
      },
      routes: [
        GoRoute(path: '/', builder: (_, __) => const DashboardScreen()),
        GoRoute(path: '/products', builder: (_, __) => const ProductsScreen()),
        GoRoute(path: '/orders', builder: (_, __) => const OrdersScreen()),
        GoRoute(
          path: '/orders/:id',
          builder: (_, state) => OrderDetailScreen(orderId: state.pathParameters['id'] ?? ''),
        ),
        GoRoute(path: '/delivery-settings', builder: (_, __) => const DeliverySettingsScreen()),
        GoRoute(path: '/users', builder: (_, __) => const UsersScreen()),
        GoRoute(
          path: '/users/:id',
          builder: (_, state) => UserDetailScreen(userId: state.pathParameters['id'] ?? ''),
        ),
        GoRoute(path: '/categories', builder: (_, __) => const CategoriesScreen()),
        GoRoute(path: '/inventory', builder: (_, __) => const InventoryScreen()),
        GoRoute(path: '/coupons', builder: (_, __) => const CouponsScreen()),
        GoRoute(path: '/reviews', builder: (_, __) => const ReviewsScreen()),
        GoRoute(path: '/banners', builder: (_, __) => const BannersScreen()),
        GoRoute(path: '/variables', builder: (_, __) => const VariablesScreen()),
        GoRoute(path: '/attributes', builder: (_, __) => const AttributesScreen()),
        GoRoute(path: '/cache', builder: (_, __) => const CacheScreen()),
        GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      ],
    ),
  ],
);
