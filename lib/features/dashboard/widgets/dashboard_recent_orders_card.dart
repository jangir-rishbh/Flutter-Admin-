import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/horizontal_scroll_box.dart';
import '../../../shared/widgets/status_badge.dart';
import '../dashboard_models.dart';

class DashboardRecentOrdersCard extends StatelessWidget {
  final DashboardSummary? summary;
  final bool loading;

  const DashboardRecentOrdersCard({
    super.key,
    required this.summary,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final orders = summary?.recentOrders ?? [];

    return RepaintBoundary(
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Recent Orders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('Latest storefront orders needing fulfillment', style: TextStyle(fontSize: 12, color: c.textMuted)),
                    ],
                  ),
                  TextButton(
                    onPressed: () => context.go('/orders'),
                    child: const Text('View All →'),
                  ),
                ],
              ),
            ),
            const Divider(),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text('No recent orders found.', style: TextStyle(color: c.textMuted, fontSize: 13)),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, tc) {
                  final minW = tc.maxWidth > 620 ? tc.maxWidth : 620.0;
                  return HorizontalScrollBox(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: minW),
                      child: DataTable(
                        columnSpacing: 18,
                        horizontalMargin: 20,
                        headingRowHeight: 42,
                        dataRowMinHeight: 52,
                        dataRowMaxHeight: 58,
                        headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                        columns: [
                          DataColumn(label: Text('ORDER ID', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('CUSTOMER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('AMOUNT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                        ],
                        rows: orders.map((o) {
                          return DataRow(
                            onSelectChanged: (_) => context.go('/orders/${o['id']}'),
                            cells: [
                              DataCell(Text(
                                (o['orderNumber'] ?? '#${o['id']}').toString(),
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: c.primary),
                              )),
                              DataCell(Text(
                                (o['customerName'] ?? 'Customer').toString(),
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                              )),
                              DataCell(Text(
                                AppConfig.formatInr(o['totalAmount'] as num? ?? 0),
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                              )),
                              DataCell(StatusBadge(status: (o['orderStatus'] ?? 'placed').toString())),
                              DataCell(Text(
                                AppConfig.formatDate(o['createdAt']?.toString()),
                                style: TextStyle(fontSize: 12, color: c.textMuted),
                              )),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
