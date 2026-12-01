import 'package:flutter/material.dart';

class UserRoleBadge extends StatelessWidget {
  final String role;

  const UserRoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final normalized = role.trim().toLowerCase();
    if (normalized == 'super_admin') {
      return const _UserPillTag(
        icon: Icons.verified_user_rounded,
        label: 'Super Admin',
        bg: Color(0xFFFDF4FF),
        fg: Color(0xFFA21CAF),
      );
    }
    if (normalized == 'admin') {
      return const _UserPillTag(
        icon: Icons.admin_panel_settings_rounded,
        label: 'Admin',
        bg: Color(0xFFF5F3FF),
        fg: Color(0xFF6D28D9),
      );
    }
    return const _UserPillTag(
      icon: Icons.person_outline_rounded,
      label: 'Customer',
      bg: Color(0xFFF1F5F9),
      fg: Color(0xFF334155),
    );
  }
}

class UserStatusBadge extends StatelessWidget {
  final String status;

  const UserStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final isSuspended = normalized == 'suspended' || normalized == 'blocked';
    if (isSuspended) {
      return const _UserPillTag(
        icon: Icons.block_rounded,
        label: 'Suspended',
        bg: Color(0xFFFFF1F2),
        fg: Color(0xFFBE123C),
      );
    }
    return const _UserPillTag(
      icon: Icons.check_circle_outline_rounded,
      label: 'Active',
      bg: Color(0xFFECFDF5),
      fg: Color(0xFF047857),
    );
  }
}

class _UserPillTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _UserPillTag({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
          ),
        ],
      ),
    );
  }
}
