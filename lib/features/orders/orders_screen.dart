import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/web_interop.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/table_pagination_footer.dart';
import '../../shared/widgets/table_skeleton_loader.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  static const int _pageSize = 20;
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String _statusFilter = '';
  String _paymentFilter = '';
  int _page = 1;
  int _total = 0;
  int _totalPages = 1;
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load([int? targetPage]) async {
    final pageToLoad = targetPage ?? _page;
    setState(() {
      _loading = true;
      _page = pageToLoad;
    });
    try {
      final res = await ApiClient.instance.dio.get('/admin/orders', queryParameters: {
        'page': pageToLoad,
        'limit': _pageSize,
        if (_statusFilter.isNotEmpty) 'status': _statusFilter,
        if (_paymentFilter.isNotEmpty) 'payment': _paymentFilter,
        if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
      });
      final json = ApiClient.unwrapMap(res);
      final raw = (json['data'] as List?) ?? [];
      final pag = (json['pagination'] as Map?) ?? {};
      final sum = json['summary'] as Map?;
      if (mounted) {
        setState(() {
          _orders = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _total = (pag['total'] as num?)?.toInt() ?? _orders.length;
          _totalPages = ((pag['totalPages'] as num?)?.toInt() ?? 1).clamp(1, 9999);
          _summary = sum != null ? Map<String, dynamic>.from(sum) : null;
        });
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _exportCsv() {
    if (_orders.isEmpty) {
      showAppToast(context, 'No orders available to export.', isError: true);
      return;
    }
    String esc(dynamic v) => '"${v.toString().replaceAll('"', '""')}"';
    final lines = <String>[
      'Order Number,Customer,Email,Items,Total INR,Payment Method,Payment Status,Order Status,Date',
      ..._orders.map((o) => [
            esc(o['orderNumber'] ?? '#${o['id']}'),
            esc(o['customerName'] ?? 'Guest'),
            esc(o['customerEmail'] ?? ''),
            esc(o['lineItemsCount'] ?? o['productsCount'] ?? 1),
            esc(o['totalAmount'] ?? 0),
            esc(o['paymentMethod'] ?? 'COD'),
            esc(o['paymentStatus'] ?? 'Pending'),
            esc(o['orderStatus'] ?? 'Placed'),
            esc(AppConfig.formatDate(o['createdAt']?.toString())),
          ].join(',')),
    ];
    downloadTextInBrowser('mababa_orders_${DateTime.now().millisecondsSinceEpoch}.csv', lines.join('\n'));
    showAppToast(context, 'Exported ${_orders.length} order(s) to CSV');
  }

  @override
  Widget build(BuildContext context) {
    final safePage = _page.clamp(1, _totalPages);
    final pageItems = _orders;

    final totalCount = (_summary?['total'] as num?)?.toInt() ?? _total;
    final paidCount = (_summary?['paid'] as num?)?.toInt() ??
        _orders.where((o) => ['paid', 'completed'].contains((o['paymentStatus'] ?? '').toString().toLowerCase())).length;
    final pendingCount = (_summary?['pending'] as num?)?.toInt() ??
        _orders.where((o) => ['placed', 'pending', 'confirmed'].contains((o['orderStatus'] ?? '').toString().toLowerCase())).length;
    final revenue = (_summary?['revenue'] as num?)?.toDouble() ??
        _orders.fold<double>(0, (s, o) => s + ((o['totalAmount'] as num?)?.toDouble() ?? 0));

    return Column(
      children: [
        AdminPageHeader(
          title: 'Orders',
          subtitle: 'Track, fulfill, ship, and manage customer orders.',
          actions: [
            OutlinedButton.icon(
              onPressed: _orders.isEmpty ? null : _exportCsv,
              icon: const Icon(Icons.download_rounded, size: 16),
              label: const Text('Export CSV'),
            ),
            OutlinedButton.icon(
              onPressed: () => _load(_page),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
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
                    KpiCard(label: 'Total Orders', value: '$totalCount', icon: Icons.shopping_bag_outlined, accentColor: AppColors.primary),
                    KpiCard(label: 'Paid Orders', value: '$paidCount', icon: Icons.check_circle_outline, accentColor: AppColors.success),
                    KpiCard(label: 'Pending Action', value: '$pendingCount', icon: Icons.schedule_outlined, accentColor: AppColors.warning),
                    KpiCard(label: 'Order Value', value: AppConfig.formatInr(revenue), icon: Icons.currency_rupee_rounded, accentColor: AppColors.info),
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
                          onSubmitted: (_) => _load(1),
                          decoration: InputDecoration(
                            hintText: 'Order ID, Customer Name, Email or Phone...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                              onPressed: () => _load(1),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 195,
                        child: DropdownButtonFormField<String>(
                          initialValue: _statusFilter,
                          decoration: const InputDecoration(labelText: 'Order Status'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                            DropdownMenuItem(value: 'Placed', child: Text('Placed')),
                            DropdownMenuItem(value: 'Confirmed', child: Text('Confirmed')),
                            DropdownMenuItem(value: 'Shipped', child: Text('Shipped')),
                            DropdownMenuItem(value: 'Out for Delivery', child: Text('Out for Delivery')),
                            DropdownMenuItem(value: 'Delivered', child: Text('Delivered')),
                            DropdownMenuItem(value: 'Return Requested', child: Text('Return Requested')),
                            DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                            DropdownMenuItem(value: 'Refunded', child: Text('Refunded')),
                          ],
                          onChanged: (v) {
                            setState(() => _statusFilter = v ?? '');
                            _load(1);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String>(
                          initialValue: _paymentFilter,
                          decoration: const InputDecoration(labelText: 'Payment Status'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('All Payments')),
                            DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                            DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                            DropdownMenuItem(value: 'Partially Refunded', child: Text('Partially Refunded')),
                            DropdownMenuItem(value: 'Refunded', child: Text('Refunded')),
                          ],
                          onChanged: (v) {
                            setState(() => _paymentFilter = v ?? '');
                            _load(1);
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
                    : _orders.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(48),
                            child: Center(
                              child: Text('No orders match your filter.', style: TextStyle(color: context.colors.textMuted)),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(
                                builder: (context, tc) {
                                  final minW = tc.maxWidth > 960 ? tc.maxWidth : 960.0;
                                  final c = context.colors;
                                  return HorizontalScrollBox(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minWidth: minW),
                                      child: DataTable(
                                        columnSpacing: 20,
                                        horizontalMargin: 20,
                                        headingRowHeight: 44,
                                        dataRowMinHeight: 56,
                                        dataRowMaxHeight: 62,
                                        headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                        columns: [
                                          DataColumn(label: Text('ORDER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('CUSTOMER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ITEMS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('TOTAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('PAYMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ORDER STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ACTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        ],
                                        rows: pageItems.map((o) {
                                          final id = o['id'].toString();
                                          return DataRow(
                                            onSelectChanged: (_) => context.go('/orders/$id'),
                                            cells: [
                                              DataCell(Text((o['orderNumber'] ?? '#$id').toString(),
                                                  style: TextStyle(fontWeight: FontWeight.w700, color: c.primary))),
                                              DataCell(Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text((o['customerName'] ?? 'Guest').toString(),
                                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                                  Text((o['customerEmail'] ?? '').toString(),
                                                      style: TextStyle(fontSize: 11, color: c.textMuted)),
                                                ],
                                              )),
                                              DataCell(Text('${o['lineItemsCount'] ?? o['productsCount'] ?? 1} pcs',
                                                  style: const TextStyle(fontSize: 12.5))),
                                              DataCell(Text(AppConfig.formatInr(o['totalAmount'] as num? ?? 0),
                                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                                              DataCell(Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text('${o['paymentMethod'] ?? 'COD'} • ',
                                                      style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                                                  StatusBadge(status: (o['paymentStatus'] ?? 'Pending').toString()),
                                                ],
                                              )),
                                              DataCell(StatusBadge(status: (o['orderStatus'] ?? 'Placed').toString())),
                                              DataCell(Text(AppConfig.formatDate(o['createdAt']?.toString()),
                                                  style: TextStyle(fontSize: 12, color: c.textMuted))),
                                              DataCell(
                                                TextButton(
                                                  onPressed: () => context.go('/orders/$id'),
                                                  child: const Text('Manage →'),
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
                                page: safePage,
                                totalPages: _totalPages,
                                totalItems: totalCount,
                                currentCount: pageItems.length,
                                itemLabel: 'orders',
                                onPrev: safePage <= 1 ? () {} : () => _load(safePage - 1),
                                onNext: safePage >= _totalPages ? () {} : () => _load(safePage + 1),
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
