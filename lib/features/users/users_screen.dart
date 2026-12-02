import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/table_pagination_footer.dart';
import '../../shared/widgets/table_skeleton_loader.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  static const int _pageSize = 20;
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _roleFilter = '';
  String _statusFilter = '';
  int _page = 1;
  int _total = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({int? page}) async {
    final targetPage = page ?? _page;
    setState(() {
      _loading = true;
      _page = targetPage;
    });
    try {
      final res = await ApiClient.instance.dio.get('/admin/users', queryParameters: {
        'page': targetPage,
        'limit': _pageSize,
        if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
        if (_roleFilter.isNotEmpty) 'role': _roleFilter,
        if (_statusFilter.isNotEmpty) 'status': _statusFilter,
      });
      final json = ApiClient.unwrapMap(res);
      final raw = (json['data'] as List?) ?? [];
      final meta = json['meta'] as Map<String, dynamic>? ?? {};
      if (mounted) {
        setState(() {
          _users = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _total = (meta['total'] as num?)?.toInt() ?? _users.length;
          _totalPages = (meta['totalPages'] as num?)?.toInt() ?? 1;
          _page = (meta['page'] as num?)?.toInt() ?? targetPage;
        });
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load users: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleStatus(Map<String, dynamic> u) async {
    final id = u['id'];
    final name = (u['fullName'] ?? u['name'] ?? u['email']).toString();
    final cur = (u['status'] ?? 'active').toString().toLowerCase();
    final next = cur == 'suspended' ? 'active' : 'suspended';
    final ok = await showConfirmDialog(
      context,
      title: next == 'suspended' ? 'Suspend Account' : 'Reactivate Account',
      message: next == 'suspended'
          ? 'Suspend "$name"? Their sessions will be revoked.'
          : 'Reactivate account for "$name"?',
      confirmLabel: next == 'suspended' ? 'Suspend' : 'Reactivate',
      isDanger: next == 'suspended',
    );
    if (!ok) return;
    try {
      final res = await ApiClient.instance.dio.patch('/admin/users/$id', data: {'status': next});
      ApiClient.unwrapMap(res);
      if (mounted) {
        showAppToast(context, 'Account updated to $next');
        _load(page: _page);
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> u) async {
    final id = u['id'];
    final name = (u['fullName'] ?? u['name'] ?? u['email']).toString();
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Account',
      message: 'Delete "$name" permanently? This action cannot be undone.',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    if (!ok) return;
    try {
      final res = await ApiClient.instance.dio.delete('/admin/users/$id');
      ApiClient.unwrapMap(res);
      if (mounted) {
        showAppToast(context, 'User deleted');
        _load(page: _page);
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _createUserDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: 'TempPass@123');
    String role = 'customer';

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Create User Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email Address')),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 10),
                TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Initial Password')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'customer', child: Text('Customer')),
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                  ],
                  onChanged: (v) => setDlg(() => role = v ?? 'customer'),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                try {
                  final res = await ApiClient.instance.dio.post('/admin/users', data: {
                    'fullName': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'phone': phoneCtrl.text.trim(),
                    'password': passCtrl.text,
                    'role': role,
                    'status': 'active',
                  });
                  ApiClient.unwrapMap(res);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) showAppToast(ctx, e.toString(), isError: true);
                }
              },
              child: const Text('Create Account'),
            ),
          ],
        ),
      ),
    );
    if (created == true && mounted) {
      showAppToast(context, 'User created successfully');
      _load(page: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _users.where((u) => (u['status'] ?? 'active').toString().toLowerCase() == 'active').length;
    final suspendedCount = _users.where((u) => (u['status'] ?? '').toString().toLowerCase() == 'suspended').length;
    final adminCount = _users.where((u) => ['admin', 'super_admin'].contains((u['role'] ?? '').toString().toLowerCase())).length;

    return Column(
      children: [
        AdminPageHeader(
          title: 'Users',
          subtitle: 'Manage customer accounts, roles, orders & security controls.',
          actions: [
            OutlinedButton.icon(onPressed: () => _load(page: _page), icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh')),
            ElevatedButton.icon(onPressed: _createUserDialog, icon: const Icon(Icons.person_add_alt_1_outlined, size: 16), label: const Text('Add User')),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final cols = w >= 1000 ? 4 : (w >= 600 ? 2 : 1);
                  const gap = 14.0;
                  final cw = (w - gap * (cols - 1)) / cols;
                  final cards = [
                    KpiCard(label: 'Total Accounts', value: '$_total', icon: Icons.people_outline, accentColor: AppColors.primary),
                    KpiCard(label: 'Active (Page)', value: '$activeCount', icon: Icons.check_circle_outline, accentColor: AppColors.success),
                    KpiCard(label: 'Suspended (Page)', value: '$suspendedCount', icon: Icons.block_rounded, accentColor: AppColors.danger),
                    KpiCard(label: 'Admins (Page)', value: '$adminCount', icon: Icons.admin_panel_settings_outlined, accentColor: AppColors.info),
                  ];
                  return Wrap(spacing: gap, runSpacing: gap, children: cards.map((k) => SizedBox(width: cw, child: k)).toList());
                },
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 280,
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (_) => _load(page: 1),
                          decoration: InputDecoration(
                            hintText: 'Search name, email or phone...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 16), onPressed: () => _load(page: 1)),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _roleFilter,
                          decoration: const InputDecoration(labelText: 'Role'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('All Roles')),
                            DropdownMenuItem(value: 'customer', child: Text('Customer')),
                            DropdownMenuItem(value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(value: 'super_admin', child: Text('Super Admin')),
                          ],
                          onChanged: (v) {
                            setState(() => _roleFilter = v ?? '');
                            _load(page: 1);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          initialValue: _statusFilter,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'active', child: Text('Active')),
                            DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                          ],
                          onChanged: (v) {
                            setState(() => _statusFilter = v ?? '');
                            _load(page: 1);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                clipBehavior: Clip.antiAlias,
                child: _loading
                    ? const TableSkeletonLoader(rows: 6)
                    : _users.isEmpty
                        ? const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No users found.')))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(
                                builder: (context, tc) {
                                  final minW = tc.maxWidth > 940 ? tc.maxWidth : 940.0;
                                  final c = context.colors;
                                  return HorizontalScrollBox(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minWidth: minW),
                                      child: DataTable(
                                        columnSpacing: 20,
                                        horizontalMargin: 20,
                                        headingRowHeight: 44,
                                        dataRowMinHeight: 56,
                                        dataRowMaxHeight: 64,
                                        headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                        columns: [
                                          DataColumn(label: Text('USER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('PHONE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ROLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ORDERS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('LIFETIME VALUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('JOINED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ACTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        ],
                                        rows: _users.map((u) {
                                          final id = u['id'];
                                          final isSuspended = (u['status'] ?? 'active').toString().toLowerCase() == 'suspended';
                                          final isSuper = (u['role'] ?? '').toString().toLowerCase() == 'super_admin';
                                          return DataRow(
                                            onSelectChanged: (_) => context.go('/users/$id'),
                                            cells: [
                                              DataCell(Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text((u['fullName'] ?? u['name'] ?? 'User').toString(),
                                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                                  Text((u['email'] ?? '').toString(), style: TextStyle(fontSize: 11, color: c.textMuted)),
                                                ],
                                              )),
                                              DataCell(Text((u['phone'] ?? '—').toString(), style: const TextStyle(fontSize: 12.5))),
                                              DataCell(StatusBadge(status: (u['role'] ?? 'customer').toString())),
                                              DataCell(StatusBadge(status: (u['status'] ?? 'active').toString())),
                                              DataCell(Text('${u['totalOrders'] ?? u['orders'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w600))),
                                              DataCell(Text(AppConfig.formatInr(u['lifetimeValue'] as num? ?? 0),
                                                  style: const TextStyle(fontWeight: FontWeight.w700))),
                                              DataCell(Text((u['joined'] ?? '—').toString(), style: TextStyle(fontSize: 12, color: c.textMuted))),
                                              DataCell(
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    TextButton(onPressed: () => context.go('/users/$id'), child: const Text('Inspect →')),
                                                    if (!isSuper)
                                                      PopupMenuButton<String>(
                                                        icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textMuted),
                                                        onSelected: (act) {
                                                          if (act == 'toggle') _toggleStatus(u);
                                                          if (act == 'delete') _deleteUser(u);
                                                        },
                                                        itemBuilder: (_) => [
                                                          PopupMenuItem(
                                                            value: 'toggle',
                                                            child: Text(isSuspended ? 'Reactivate Account' : 'Suspend Account'),
                                                          ),
                                                          const PopupMenuItem(
                                                            value: 'delete',
                                                            child: Text('Delete User', style: TextStyle(color: AppColors.danger)),
                                                          ),
                                                        ],
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              TablePaginationFooter(
                                page: _page,
                                totalPages: _totalPages,
                                totalItems: _total,
                                currentCount: _users.length,
                                itemLabel: 'users',
                                onPrev: () => _load(page: (_page - 1).clamp(1, _totalPages)),
                                onNext: () => _load(page: (_page + 1).clamp(1, _totalPages)),
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
