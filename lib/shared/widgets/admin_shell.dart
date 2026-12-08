import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/auth/auth_service.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import 'brand_logo.dart';
import 'confirm_dialog.dart';
import 'theme_mode_pill.dart';

class NavItemConfig {
  final String label;
  final String route;
  final IconData icon;
  final String section;

  const NavItemConfig({
    required this.label,
    required this.route,
    required this.icon,
    required this.section,
  });
}

const List<NavItemConfig> adminNavItems = [
  NavItemConfig(label: 'Dashboard', route: '/', icon: Icons.dashboard_outlined, section: 'Overview'),
  NavItemConfig(label: 'Products', route: '/products', icon: Icons.inventory_2_outlined, section: 'Catalog'),
  NavItemConfig(label: 'Orders', route: '/orders', icon: Icons.shopping_bag_outlined, section: 'Sales'),
  NavItemConfig(label: 'Delivery Settings', route: '/delivery-settings', icon: Icons.local_shipping_outlined, section: 'Sales'),
  NavItemConfig(label: 'Users', route: '/users', icon: Icons.people_outline, section: 'Customers'),
  NavItemConfig(label: 'Categories', route: '/categories', icon: Icons.account_tree_outlined, section: 'Catalog'),
  NavItemConfig(label: 'Inventory', route: '/inventory', icon: Icons.warehouse_outlined, section: 'Catalog'),
  NavItemConfig(label: 'Coupons', route: '/coupons', icon: Icons.confirmation_number_outlined, section: 'Marketing'),
  NavItemConfig(label: 'Reviews', route: '/reviews', icon: Icons.star_outline, section: 'Marketing'),
  NavItemConfig(label: 'Banners', route: '/banners', icon: Icons.image_outlined, section: 'Marketing'),
  NavItemConfig(label: 'Variables', route: '/variables', icon: Icons.tune_outlined, section: 'Catalog'),
  NavItemConfig(label: 'Attributes', route: '/attributes', icon: Icons.label_outline, section: 'Catalog'),
  NavItemConfig(label: 'Cache & Redis', route: '/cache', icon: Icons.storage_outlined, section: 'System'),
  NavItemConfig(label: 'Settings', route: '/settings', icon: Icons.settings_outlined, section: 'System'),
];

class AdminShell extends StatefulWidget {
  final Widget child;
  final String currentPath;

  const AdminShell({
    super.key,
    required this.child,
    required this.currentPath,
  });

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const _sidebarVisibleKey = 'mb_admin_sidebar_visible';
  bool _collapsed = false;
  bool _sidebarVisible = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _loadSidebarPref();
  }

  Future<void> _loadSidebarPref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_sidebarVisibleKey);
      if (saved != null && mounted && saved != _sidebarVisible) {
        setState(() => _sidebarVisible = saved);
      }
    } catch (_) {}
  }

  Future<void> _toggleSidebarVisibility() async {
    final next = !_sidebarVisible;
    setState(() => _sidebarVisible = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_sidebarVisibleKey, next);
    } catch (_) {}
  }

  bool _isActive(String itemRoute) {
    if (itemRoute == '/') return widget.currentPath == '/';
    return widget.currentPath == itemRoute || widget.currentPath.startsWith('$itemRoute/');
  }

  Future<void> _openQuickSearch() async {
    final searchCtrl = TextEditingController();
    final route = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setDlg) {
            final q = query.trim().toLowerCase();
            final matches = q.isEmpty
                ? adminNavItems
                : adminNavItems.where((n) {
                    return n.label.toLowerCase().contains(q) ||
                        n.section.toLowerCase().contains(q) ||
                        n.route.toLowerCase().contains(q);
                  }).toList();
            return AlertDialog(
              titlePadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              title: TextField(
                controller: searchCtrl,
                autofocus: true,
                onChanged: (v) => setDlg(() => query = v),
                onSubmitted: (_) {
                  if (matches.isNotEmpty) Navigator.of(ctx).pop(matches.first.route);
                },
                decoration: const InputDecoration(
                  hintText: 'Jump to page (Products, Orders, Categories, Inventory...)',
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  isDense: true,
                ),
              ),
              content: SizedBox(
                width: 440,
                height: 320,
                child: matches.isEmpty
                    ? Center(
                        child: Text('No matching pages', style: TextStyle(color: ctx.colors.textMuted)),
                      )
                    : ListView.separated(
                        itemCount: matches.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (ctx, i) {
                          final item = matches[i];
                          final active = _isActive(item.route);
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            tileColor: active ? ctx.colors.primarySoft : null,
                            leading: Icon(item.icon, size: 19, color: active ? ctx.colors.primary : ctx.colors.textSecondary),
                            title: Text(item.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            subtitle: Text('${item.section} • ${item.route}', style: TextStyle(fontSize: 11, color: ctx.colors.textMuted)),
                            trailing: const Icon(Icons.keyboard_return_rounded, size: 15),
                            onTap: () => Navigator.of(ctx).pop(item.route),
                          );
                        },
                      ),
              ),
            );
          },
        );
      },
    );
    searchCtrl.dispose();
    if (route != null && mounted) {
      context.go(route);
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to log out of Ma Baba Admin Console?',
      confirmLabel: 'Logout',
      isDanger: true,
    );
    if (confirmed) {
      await AuthController.instance.logout();
      if (mounted) context.go('/login');
    }
  }

  Widget _buildSidebarContent({bool inDrawer = false}) {
    final isCompact = !inDrawer && _collapsed;
    final user = AuthController.instance.user;

    return Container(
      width: isCompact ? 76 : 252,
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          // Brand Header with Official Ma Baba Store Logo
          Container(
            height: 64,
            padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.sidebarBorder)),
            ),
            child: Row(
              children: [
                const MaBabaLogo(size: 38, showBorder: false),
                if (!isCompact) ...[
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ma Baba Store',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        Text(
                          'ADMIN CONSOLE',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (!inDrawer)
                  IconButton(
                    onPressed: () => setState(() => _collapsed = !_collapsed),
                    tooltip: isCompact ? 'Expand sidebar' : 'Collapse sidebar',
                    icon: Icon(
                      isCompact ? Icons.chevron_right : Icons.chevron_left,
                      color: const Color(0xFF94A3B8),
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  ),
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              itemCount: adminNavItems.length,
              itemBuilder: (context, idx) {
                final item = adminNavItems[idx];
                final active = _isActive(item.route);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Material(
                    color: active ? AppColors.sidebarActive : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      hoverColor: Colors.white.withValues(alpha: 0.06),
                      onTap: () {
                        if (inDrawer) Navigator.of(context).pop();
                        context.go(item.route);
                      },
                      child: Tooltip(
                        message: isCompact ? item.label : '',
                        child: Container(
                          height: 40,
                          padding: EdgeInsets.symmetric(horizontal: isCompact ? 0 : 12),
                          child: Row(
                            mainAxisAlignment: isCompact ? MainAxisAlignment.center : MainAxisAlignment.start,
                            children: [
                              Icon(
                                item.icon,
                                size: 19,
                                color: active ? Colors.white : AppColors.sidebarText,
                              ),
                              if (!isCompact) ...[
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: active ? Colors.white : AppColors.sidebarText,
                                      fontSize: 13,
                                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // User & Logout Footer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.sidebarBorder)),
            ),
            child: Column(
              children: [
                if (!isCompact && user != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            (user.fullName.isNotEmpty ? user.fullName[0] : 'A').toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                user.role.toUpperCase(),
                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    hoverColor: AppColors.danger.withValues(alpha: 0.16),
                    onTap: _handleLogout,
                    child: Container(
                      height: 38,
                      padding: EdgeInsets.symmetric(horizontal: isCompact ? 0 : 12),
                      child: Row(
                        mainAxisAlignment: isCompact ? MainAxisAlignment.center : MainAxisAlignment.start,
                        children: [
                          const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFFDA4AF)),
                          if (!isCompact) ...[
                            const SizedBox(width: 10),
                            const Text(
                              'Logout',
                              style: TextStyle(color: Color(0xFFFDA4AF), fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTopHeader(BuildContext context) {
    final c = context.colors;
    final user = AuthController.instance.user;
    final isLocal = AppConfig.isLocalEnvironment;

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Tooltip(
            message: _sidebarVisible ? 'Hide Sidebar' : 'Show Sidebar',
            child: InkWell(
              onTap: _toggleSidebarVisibility,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: c.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: c.border),
                ),
                child: Icon(
                  _sidebarVisible ? Icons.menu_open_rounded : Icons.menu_rounded,
                  size: 19,
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                const MaBabaLogo(size: 32),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ma Baba Cloth Store',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.textPrimary),
                      ),
                      Text(
                        'AdminStore Management Console',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: c.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isLocal ? c.successSoft : c.infoSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: (isLocal ? c.success : c.info).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isLocal ? c.success : c.info,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            isLocal ? 'Local • SQLite' : 'Production • Supabase',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: isLocal ? c.success : c.info,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: _openQuickSearch,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_rounded, size: 15, color: c.textMuted),
                  const SizedBox(width: 6),
                  Text('Jump', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: c.border),
                    ),
                    child: Text('Ctrl+K', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: c.textSecondary)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          const ThemeModePill(),
          if (user != null) ...[
            const SizedBox(width: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: c.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: c.primary,
                    child: Text(
                      (user.fullName.isNotEmpty ? user.fullName[0] : 'A').toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 7),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 1024;
    final c = context.colors;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): _openQuickSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openQuickSearch,
      },
      child: Focus(
        autofocus: false,
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: c.bg,
          drawer: isWide ? null : Drawer(child: _buildSidebarContent(inDrawer: true)),
          appBar: isWide
              ? null
              : AppBar(
                  backgroundColor: c.surface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Divider(height: 1, color: c.border),
                  ),
                  leading: IconButton(
                    icon: Icon(Icons.menu_rounded, color: c.textPrimary),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  titleSpacing: 0,
                  title: Row(
                    children: [
                      const MaBabaLogo(size: 28),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Ma Baba Admin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Quick Jump (Ctrl+K)',
                      icon: Icon(Icons.search_rounded, color: c.textPrimary, size: 20),
                      onPressed: _openQuickSearch,
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Center(child: ThemeModePill(compact: true)),
                    ),
                  ],
                ),
          body: Row(
            children: [
              if (isWide)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: _sidebarVisible ? (_collapsed ? 76.0 : 252.0) : 0.0,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: _collapsed ? 76.0 : 252.0,
                      maxWidth: _collapsed ? 76.0 : 252.0,
                      child: _buildSidebarContent(),
                    ),
                  ),
                ),
              Expanded(
                child: SafeArea(
                  top: !isWide,
                  child: Column(
                    children: [
                      if (isWide) _buildDesktopTopHeader(context),
                      Expanded(child: widget.child),
                    ],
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

class AdminPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> actions;

  const AdminPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: c.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12.5, color: c.textMuted),
              ),
            ],
          ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
        ],
      ),
    );
  }
}
