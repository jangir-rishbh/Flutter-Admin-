import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status.trim().toLowerCase();
    Color bg = c.surfaceSubtle;
    Color fg = c.textSecondary;
    Color border = c.border;

    if (['active', 'delivered', 'paid', 'cod paid', 'completed', 'success', 'connected', 'healthy', 'hit'].contains(s)) {
      bg = c.successSoft;
      fg = c.success;
      border = c.success.withValues(alpha: 0.3);
    } else if (['draft', 'pending', 'placed', 'processing', 'in transit', 'shipped', 'return requested', 'miss'].contains(s)) {
      bg = c.warningSoft;
      fg = c.warning;
      border = c.warning.withValues(alpha: 0.3);
    } else if (['confirmed', 'out for delivery', 'admin', 'super_admin', 'variable', 'restocked'].contains(s)) {
      bg = c.primarySoft;
      fg = c.primary;
      border = c.primary.withValues(alpha: 0.3);
    } else if (['refunded', 'partially refunded'].contains(s)) {
      const purple = Color(0xFF9333EA);
      bg = purple.withValues(alpha: 0.12);
      fg = purple;
      border = purple.withValues(alpha: 0.3);
    } else if (['cancelled', 'failed', 'blocked', 'suspended', 'out of stock', 'error', 'inactive'].contains(s)) {
      bg = c.dangerSoft;
      fg = c.danger;
      border = c.danger.withValues(alpha: 0.3);
    }

    final display = status.isEmpty ? '—' : status[0].toUpperCase() + status.substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        display,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
