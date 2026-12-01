import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/confirm_dialog.dart';

class UserAccountControlsCard extends StatefulWidget {
  final String userId;
  final int? numericUserId;
  final String fullName;
  final String email;
  final String initialRole;
  final String initialStatus;
  final Future<void> Function() onReload;

  const UserAccountControlsCard({
    super.key,
    required this.userId,
    required this.numericUserId,
    required this.fullName,
    required this.email,
    required this.initialRole,
    required this.initialStatus,
    required this.onReload,
  });

  @override
  State<UserAccountControlsCard> createState() => _UserAccountControlsCardState();
}

class _UserAccountControlsCardState extends State<UserAccountControlsCard> {
  late String _selectedRole;
  bool _busyRole = false;
  bool _busyStatus = false;
  bool _busyDelete = false;
  ({bool isError, String message})? _feedback;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole == 'admin' ? 'admin' : 'customer';
  }

  @override
  void didUpdateWidget(covariant UserAccountControlsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRole != widget.initialRole) {
      _selectedRole = widget.initialRole == 'admin' ? 'admin' : 'customer';
    }
  }

  Future<void> _updateStatus(String nextStatus) async {
    final isReactivating = nextStatus == 'active';
    final confirmed = await showConfirmDialog(
      context,
      title: isReactivating ? 'Reactivate Account' : 'Suspend Account',
      message: isReactivating
          ? 'Reactivate account for "${widget.fullName}"?'
          : 'Suspend account for "${widget.fullName}"? Their sessions will be revoked and they will not be able to log in.',
      confirmLabel: isReactivating ? 'Reactivate Account' : 'Suspend Account',
      isDanger: !isReactivating,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busyStatus = true;
      _feedback = null;
    });
    try {
      final res = await ApiClient.instance.dio.patch(
        '/admin/users/${widget.userId}',
        data: {'status': nextStatus},
      );
      ApiClient.unwrapMap(res);
      final msg = isReactivating
          ? 'Account reactivated.'
          : 'Account suspended and sessions revoked.';
      if (mounted) {
        showAppToast(context, msg);
        await widget.onReload();
        if (mounted) setState(() => _feedback = (isError: false, message: msg));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _feedback = (isError: true, message: e.toString()));
        showAppToast(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _busyStatus = false);
    }
  }

  Future<void> _saveRole() async {
    if (_selectedRole == widget.initialRole) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Change Account Role',
      message: 'Change role for "${widget.fullName}" to ${_selectedRole.toUpperCase()}? Permissions take effect immediately.',
      confirmLabel: 'Save Role',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busyRole = true;
      _feedback = null;
    });
    try {
      final res = await ApiClient.instance.dio.patch(
        '/admin/users/${widget.userId}',
        data: {'role': _selectedRole},
      );
      ApiClient.unwrapMap(res);
      final msg = 'Role updated to ${_selectedRole.toUpperCase()}.';
      if (mounted) {
        showAppToast(context, msg);
        await widget.onReload();
        if (mounted) setState(() => _feedback = (isError: false, message: msg));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _feedback = (isError: true, message: e.toString()));
        showAppToast(context, e.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _busyRole = false);
    }
  }

  Future<void> _deleteUser() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete Account Permanently',
      message: 'Delete "${widget.fullName}" (#${widget.userId})? This action cannot be undone.',
      confirmLabel: 'Delete User',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busyDelete = true);
    try {
      final res = await ApiClient.instance.dio.delete('/admin/users/${widget.userId}');
      ApiClient.unwrapMap(res);
      if (mounted) {
        showAppToast(context, 'User "${widget.fullName}" deleted.');
        context.go('/users');
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyDelete = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currentUser = AuthController.instance.user;
    final isSelf = currentUser != null &&
        (currentUser.id == widget.numericUserId ||
            currentUser.email.trim().toLowerCase() == widget.email.trim().toLowerCase());
    final isSuperAdmin =
        widget.initialRole == 'super_admin' || widget.email.trim().toLowerCase() == 'admin@mababa.store';
    final isSuspended = widget.initialStatus == 'suspended' || widget.initialStatus == 'blocked';
    final locked = isSuperAdmin || isSelf;
    final currentIsSuperAdmin = (currentUser?.role ?? '').toLowerCase() == 'super_admin';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.shield_outlined, size: 17, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  'ADMINISTRATIVE CONTROLS',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Manage system privileges, account access status, and security states.',
              style: TextStyle(fontSize: 11.5, color: c.textMuted),
            ),
            const SizedBox(height: 14),

            if (_feedback != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: _feedback!.isError ? c.dangerSoft : c.successSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_feedback!.isError ? c.danger : c.success).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _feedback!.isError ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                      size: 16,
                      color: _feedback!.isError ? c.danger : c.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _feedback!.message,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _feedback!.isError ? c.danger : c.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            if (isSuperAdmin) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.shield_rounded, size: 20, color: c.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Protected Primary Account',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.textPrimary),
                          ),
                          Text(
                            'Super admin credentials cannot be suspended or demoted.',
                            style: TextStyle(fontSize: 11, color: c.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ] else if (isSelf) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.warning.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 20, color: c.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This is your currently active session. You cannot alter your own role or status.',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            Divider(color: c.border),
            const SizedBox(height: 12),

            Text(
              'ACCOUNT ROLE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: c.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedRole,
                    isExpanded: true,
                    decoration: const InputDecoration(isDense: true),
                    items: const [
                      DropdownMenuItem(value: 'customer', child: Text('Customer (Storefront Access Only)')),
                      DropdownMenuItem(value: 'admin', child: Text('Administrator (Panel Access)')),
                    ],
                    onChanged: (locked || _busyRole)
                        ? null
                        : (v) {
                            if (v != null) setState(() => _selectedRole = v);
                          },
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: (locked || _busyRole || _selectedRole == widget.initialRole) ? null : _saveRole,
                  child: _busyRole
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save Role'),
                ),
              ],
            ),

            const SizedBox(height: 18),
            Divider(color: c.border),
            const SizedBox(height: 12),

            Text(
              'ACCOUNT STATUS & ACCESS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: c.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSuspended ? 'Account Suspended' : 'Account Active',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSuspended
                              ? 'This user is currently blocked from signing in.'
                              : 'This user has full access to their account and orders.',
                          style: TextStyle(fontSize: 11, color: c.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (isSuspended)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: c.success),
                      onPressed: (locked || _busyStatus) ? null : () => _updateStatus('active'),
                      icon: _busyStatus
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_circle_outline_rounded, size: 15),
                      label: const Text('Reactivate Account'),
                    )
                  else
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.danger,
                        backgroundColor: c.dangerSoft,
                        side: BorderSide(color: c.danger.withValues(alpha: 0.35)),
                      ),
                      onPressed: (locked || _busyStatus) ? null : () => _updateStatus('suspended'),
                      icon: _busyStatus
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: c.danger),
                            )
                          : const Icon(Icons.block_rounded, size: 15),
                      label: const Text('Suspend Account'),
                    ),
                ],
              ),
            ),

            if (currentIsSuperAdmin && !locked) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: c.danger),
                  onPressed: _busyDelete ? null : _deleteUser,
                  icon: _busyDelete
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: c.danger),
                        )
                      : const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Delete Account'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
