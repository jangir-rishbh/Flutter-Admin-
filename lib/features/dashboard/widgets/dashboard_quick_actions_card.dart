import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';

class DashboardQuickActionsCard extends StatelessWidget {
  const DashboardQuickActionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final quickLinks = [
      (Icons.inventory_2_outlined, 'Products Catalog', 'Add, edit, or search items', '/products', c.primary),
      (Icons.warehouse_outlined, 'Inventory Monitor', 'Update stock & thresholds', '/inventory', c.warning),
      (Icons.account_tree_outlined, 'Categories & Brands', 'Manage category hierarchy', '/categories', c.info),
      (Icons.storage_outlined, 'Redis Cache Control', 'Clear cache & adjust 10 TTLs', '/cache', c.success),
    ];

    return RepaintBoundary(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quick Actions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Jump directly to frequent console tasks', style: TextStyle(fontSize: 12, color: c.textMuted)),
              const SizedBox(height: 16),
              ...quickLinks.map((q) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => context.go(q.$4),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.border),
                        color: c.surfaceSubtle.withValues(alpha: c.isDark ? 0.55 : 0.7),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 36,
                            width: 36,
                            decoration: BoxDecoration(
                              color: q.$5.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(q.$1, color: q.$5, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(q.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text(q.$3, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, size: 18, color: c.textMuted),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
