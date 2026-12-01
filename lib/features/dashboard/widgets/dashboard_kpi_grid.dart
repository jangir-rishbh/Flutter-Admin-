import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/kpi_card.dart';
import '../dashboard_models.dart';

class DashboardKpiGrid extends StatelessWidget {
  final DashboardSummary? summary;
  final bool loading;

  const DashboardKpiGrid({
    super.key,
    required this.summary,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final cols = w >= 1200 ? 3 : (w >= 700 ? 2 : 1);
          const spacing = 16.0;
          final cardW = (w - spacing * (cols - 1)) / cols;
          final items = [
            KpiCard(
              label: 'Total Revenue',
              value: loading ? '...' : AppConfig.formatInr(s?.totalRevenue ?? 0),
              subtext: 'Paid orders cumulative',
              icon: Icons.currency_rupee_rounded,
              accentColor: AppColors.success,
              onTap: () => context.go('/orders'),
            ),
            KpiCard(
              label: 'Total Orders',
              value: loading ? '...' : '${s?.orderCount ?? 0}',
              subtext: 'All storefront orders',
              icon: Icons.shopping_bag_outlined,
              accentColor: AppColors.primary,
              onTap: () => context.go('/orders'),
            ),
            KpiCard(
              label: 'Products Catalog',
              value: loading ? '...' : '${s?.productCount ?? 0}',
              subtext: 'Active & draft items',
              icon: Icons.inventory_2_outlined,
              accentColor: AppColors.info,
              onTap: () => context.go('/products'),
            ),
            KpiCard(
              label: 'Registered Users',
              value: loading ? '...' : '${s?.userCount ?? 0}',
              subtext: 'Customer & admin profiles',
              icon: Icons.people_outline,
              accentColor: const Color(0xFF7C3AED),
              onTap: () => context.go('/users'),
            ),
            KpiCard(
              label: 'Variation Groups',
              value: loading ? '...' : '${s?.variableCount ?? 0}',
              subtext: 'Colors, sizes & options',
              icon: Icons.tune_outlined,
              accentColor: const Color(0xFF0D9488),
              onTap: () => context.go('/variables'),
            ),
            KpiCard(
              label: 'Low Stock Alerts',
              value: loading ? '...' : '${s?.lowStockCount ?? 0}',
              subtext: 'Items with stock ≤ 5 pcs',
              icon: Icons.warning_amber_rounded,
              accentColor: (s?.lowStockCount ?? 0) > 0 ? AppColors.danger : AppColors.success,
              onTap: () => context.go('/inventory'),
            ),
          ];
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: items.map((c) => SizedBox(width: cardW, child: c)).toList(),
          );
        },
      ),
    );
  }
}
