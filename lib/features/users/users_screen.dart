import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/status_badge.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _roleFilter = '';
  String _statusFilter = '';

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

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/users', queryParameters: {
        'limit': 50,
        if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
        if (_roleFilter.isNotEmpty) 'role': _roleFilter,
        if (_statusFilter.isNotEmpty) 'status': _statusFilter,
      });
      final json = ApiClient.unwrapMap(res);
      final raw = (json['data'] as List?) ?? [];
      if (mounted) {
        setState(() => _users = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load users: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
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
    if (created == true) {
      showAppToast(context, 'User created successfully');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminPageHeader(
          title: 'Users',
          subtitle: 'Manage customer accounts, roles, orders & security controls.',
          actions: [
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh')),
            ElevatedButton.icon(onPressed: _createUserDialog, icon: const Icon(Icons.person_add_alt_1_outlined, size: 16), label: const Text('Add User')),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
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
                          onSubmitted: (_) => _load(),
                          decoration: InputDecoration(
                            hintText: 'Search name, email or phone...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 16), onPressed: _load),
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
                            _load();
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
                            _load();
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
                    ? const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
                    : _users.isEmpty
                        ? const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No users found.')))
                        : LayoutBuilder(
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
                                          DataCell(TextButton(onPressed: () => context.go('/users/$id'), child: const Text('Inspect →'))),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
