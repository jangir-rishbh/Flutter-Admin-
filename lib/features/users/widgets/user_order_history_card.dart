import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/horizontal_scroll_box.dart';
import '../../../shared/widgets/status_badge.dart';

class UserOrderHistoryCard extends StatelessWidget {
  final List<Map> orders;

  const UserOrderHistoryCard({super.key, required this.orders});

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.inventory_2_outlined, size: 17, color: c.primary),
                          const SizedBox(width: 8),
                          Text(
                            'ORDER HISTORY',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Recent orders placed by this customer.',
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.primary.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    '${orders.length} orders',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: c.border),
            if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 34),
                child: Column(
                  children: [
                    Icon(Icons.shopping_bag_outlined, size: 32, color: c.textMuted.withValues(alpha: 0.5)),
                    const SizedBox(height: 8),
                    Text(
                      'No orders placed yet.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textMuted),
                    ),
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, tc) {
                  final minW = tc.maxWidth > 540 ? tc.maxWidth : 540.0;
                  return HorizontalScrollBox(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: minW),
                      child: DataTable(
                        columnSpacing: 18,
                        horizontalMargin: 8,
                        headingRowHeight: 40,
                        dataRowMinHeight: 50,
                        dataRowMaxHeight: 56,
                        columns: [
                          DataColumn(label: Text('ORDER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(label: Text('PAYMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                          DataColumn(numeric: true, label: Text('TOTAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                        ],
                        rows: orders.map((o) {
                          final orderId = o['id'];
                          final orderNum = (o['orderNumber'] ?? '#$orderId').toString();
                          final pStatus = (o['paymentStatus'] ?? 'Pending').toString();
                          return DataRow(
                            onSelectChanged: (_) => context.go('/orders/$orderId'),
                            cells: [
                              DataCell(
                                Text(
                                  orderNum,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: c.primary,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  AppConfig.formatDate(o['createdAt']?.toString()),
                                  style: TextStyle(fontSize: 12, color: c.textMuted),
                                ),
                              ),
                              DataCell(StatusBadge(status: (o['orderStatus'] ?? 'Placed').toString())),
                              DataCell(StatusBadge(status: pStatus)),
                              DataCell(
                                Text(
                                  AppConfig.formatInr(o['totalAmount'] as num? ?? 0),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: c.textPrimary,
                                  ),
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
          ],
        ),
      ),
    );
  }
}
