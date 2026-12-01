import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';

class UserPersonalInfoCard extends StatelessWidget {
  final String fullName;
  final String email;
  final String phone;
  final String gender;
  final String dob;
  final String joined;

  const UserPersonalInfoCard({
    super.key,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.dob,
    required this.joined,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 17, color: c.primary),
                const SizedBox(width: 8),
                Text(
                  'PERSONAL INFORMATION',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: c.border),
            const SizedBox(height: 14),
            _InfoRowTile(icon: Icons.person_outline_rounded, label: 'Full Name', value: fullName),
            const SizedBox(height: 10),
            _InfoRowTile(icon: Icons.mail_outline_rounded, label: 'Email', value: email),
            const SizedBox(height: 10),
            _InfoRowTile(icon: Icons.phone_outlined, label: 'Mobile', value: phone.isEmpty ? '—' : phone),
            const SizedBox(height: 10),
            _InfoRowTile(icon: Icons.wc_rounded, label: 'Gender', value: gender.isEmpty ? '—' : gender),
            const SizedBox(height: 10),
            _InfoRowTile(
              icon: Icons.cake_outlined,
              label: 'Date of Birth',
              value: dob.isEmpty ? '—' : AppConfig.formatDate(dob),
            ),
            const SizedBox(height: 10),
            _InfoRowTile(icon: Icons.calendar_today_outlined, label: 'Member Since', value: joined),
          ],
        ),
      ),
    );
  }
}

class _InfoRowTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRowTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: c.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: c.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: c.textMuted,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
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
