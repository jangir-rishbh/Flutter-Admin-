import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_admin/core/config/app_config.dart';
import 'package:new_admin/core/theme/app_theme.dart';
import 'package:new_admin/features/auth/login_screen.dart';
import 'package:new_admin/features/orders/widgets/order_invoice_modal.dart';
import 'package:new_admin/features/users/user_detail_screen.dart';
import 'package:new_admin/features/variables/variables_screen.dart';
import 'package:new_admin/shared/widgets/admin_shell.dart';
import 'package:new_admin/shared/widgets/brand_logo.dart';
import 'package:new_admin/shared/widgets/kpi_card.dart';
import 'package:new_admin/shared/widgets/status_badge.dart';
import 'package:new_admin/shared/widgets/table_pagination_footer.dart';
import 'package:new_admin/shared/widgets/table_skeleton_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeController.instance.setThemeMode(ThemeMode.system);
  });

  testWidgets('LoginScreen renders logo, centered UI and switches System/Light/Dark modes cleanly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: ListenableBuilder(
          listenable: ThemeController.instance,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeController.instance.themeMode,
            home: const LoginScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaBabaLogo), findsOneWidget);
    expect(find.text('Ma Baba Cloth Store'), findsOneWidget);
    expect(find.text('Super Admin Panel'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Sign In to Admin'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(ThemeController.instance.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(ThemeController.instance.themeMode, ThemeMode.light);

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(ThemeController.instance.themeMode, ThemeMode.system);
  });

  testWidgets('LoginScreen renders mobile layout cleanly without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign in to continue'), findsOneWidget);
  });

  testWidgets('AdminShell desktop header shows Logo + Mode Switcher & switches all sections cleanly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: ThemeController.instance,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeController.instance.themeMode,
          home: AdminShell(
            currentPath: '/',
            child: Column(
              children: const [
                AdminPageHeader(title: 'Dashboard', subtitle: 'Overview'),
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: KpiCard(label: 'Orders', value: '12', icon: Icons.shopping_bag_outlined)),
                      SizedBox(width: 12),
                      StatusBadge(status: 'Active'),
                      SizedBox(width: 8),
                      StatusBadge(status: 'Draft'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaBabaLogo), findsNWidgets(2));
    expect(find.text('AdminStore Management Console'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(tester.getSize(find.byType(AdminPageHeader)).width, greaterThanOrEqualTo(1000));

    // Hide & Show Sidebar test
    await tester.tap(find.byTooltip('Hide Sidebar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show Sidebar'), findsOneWidget);

    await tester.tap(find.byTooltip('Show Sidebar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Hide Sidebar'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(ThemeController.instance.themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AdminShell mobile AppBar renders Logo + compact Mode Switcher without overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: ThemeController.instance,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeController.instance.themeMode,
          home: const AdminShell(
            currentPath: '/products',
            child: AdminPageHeader(title: 'Products', subtitle: 'Catalog'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ma Baba Admin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('AppConfig.parseEnvString parses .env.local comments, quotes, and URLs cleanly', () {
    final parsed = AppConfig.parseEnvString('''
# Local Django server
API_URL="http://localhost:8000/api"
EMPTY_VAR=
NEXT_PUBLIC_API_URL='https://api.example.com/api'
''');
    expect(parsed['API_URL'], 'http://localhost:8000/api');
    expect(parsed['EMPTY_VAR'], '');
    expect(parsed['NEXT_PUBLIC_API_URL'], 'https://api.example.com/api');
  });

  testWidgets('VariablesScreen renders Catalog Variables header and opens Next.js 5-field Add form', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: VariablesScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Catalog Variables'), findsOneWidget);
    await tester.tap(find.text('Add Variable').first);
    await tester.pumpAndSettle();

    expect(find.text('Create New Catalog Variable'), findsOneWidget);
    expect(find.text('Bulk Add / Paste'), findsOneWidget);
    expect(find.text('Add Value'), findsOneWidget);

    await tester.tap(find.text('Bulk Add / Paste'));
    await tester.pumpAndSettle();
    expect(find.text('+ Add All Values'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('UserDetailScreen matches Next.js Inspect layout with banner, stats, orders, addresses & controls', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: UserDetailScreen(
            userId: '14',
            initialData: {
              'id': 14,
              'fullName': 'Rishabh Lamdiwal',
              'email': 'rishbhlamdiwal@gmail.com',
              'phone': '+91 9876543210',
              'emailVerified': true,
              'status': 'active',
              'role': 'customer',
              'lastLoginAt': '2026-11-30T10:00:00Z',
              'gender': 'Male',
              'dob': '1998-05-12',
              'joined': '10 Nov 2026',
              'lifetimeValue': 2499,
              'paidOrders': 2,
              'totalOrders': 2,
              'addresses': [
                {
                  'id': 1,
                  'label': 'Home',
                  'isDefault': true,
                  'fullName': 'Rishabh Lamdiwal',
                  'phone': '+91 9876543210',
                  'addressLine': '12 MG Road',
                  'city': 'Jaipur',
                  'state': 'Rajasthan',
                  'pincode': '302001',
                  'country': 'India',
                },
              ],
              'orders': [
                {
                  'id': 101,
                  'orderNumber': '#MB000101',
                  'createdAt': '2026-11-28T09:00:00Z',
                  'orderStatus': 'Delivered',
                  'paymentStatus': 'Paid',
                  'totalAmount': 1299,
                },
              ],
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Customer Profile'), findsOneWidget);
    expect(find.text('LIFETIME VALUE (LTV)'), findsOneWidget);
    expect(find.text('TOTAL ORDERS'), findsOneWidget);
    expect(find.text('LAST SIGN IN'), findsOneWidget);
    expect(find.text('ORDER HISTORY'), findsOneWidget);
    expect(find.text('DELIVERY ADDRESSES'), findsOneWidget);
    expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
    expect(find.text('ADMINISTRATIVE CONTROLS'), findsOneWidget);
    expect(find.text('Save Role'), findsOneWidget);
    expect(find.text('Suspend Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TableSkeletonLoader & TablePaginationFooter render cleanly and paginate', (WidgetTester tester) async {
    bool nextClicked = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              const TableSkeletonLoader(rows: 3),
              TablePaginationFooter(
                page: 1,
                totalPages: 4,
                totalItems: 80,
                currentCount: 20,
                onNext: () => nextClicked = true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Showing 20 of 80 items • Page 1 of 4'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(nextClicked, true);
  });

  testWidgets('OrderInvoiceModal toggles GST Tax Invoice and Thermal Shipping Label', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showOrderInvoiceModal(ctx, {
                'orderNumber': '#MB-505',
                'createdAt': '2026-12-01T10:00:00Z',
                'paymentMethod': 'COD',
                'paymentStatus': 'Pending',
                'totalAmount': 1499,
                'customer': {'name': 'Aarav Sharma', 'phone': '9999999999'},
                'shippingAddress': {
                  'fullName': 'Aarav Sharma',
                  'address_line1': '24 Johari Bazar',
                  'city': 'Jaipur',
                  'state': 'Rajasthan',
                  'pincode': '302003',
                },
                'products': [
                  {
                    'title': 'Cotton Kurta',
                    'selectedSize': 'L',
                    'selectedColor': 'White',
                    'quantity': 1,
                    'lineTotal': 1499,
                  },
                ],
              }),
              child: const Text('Open Invoice'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Invoice'));
    await tester.pumpAndSettle();
    expect(find.text('GST Tax Invoice'), findsOneWidget);
    expect(find.text('TAX INVOICE'), findsOneWidget);

    await tester.tap(find.text('Shipping Label'));
    await tester.pumpAndSettle();
    expect(find.text('Thermal Shipping Label (4×6)'), findsOneWidget);
    expect(find.text('Print Shipping Label'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
