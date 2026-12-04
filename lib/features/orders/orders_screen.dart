import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  static const List<({String value, String label})> _statusChipDefs = [
    (value: '', label: 'All'),
    (value: 'Placed', label: 'Placed'),
    (value: 'Confirmed', label: 'Confirmed'),
    (value: 'Shipped', label: 'Shipped'),
    (value: 'Out for Delivery', label: 'Out for Delivery'),
    (value: 'Delivered', label: 'Delivered'),
    (value: 'Return Requested', label: 'Return Requested'),
    (value: 'Cancelled', label: 'Cancelled'),
    (value: 'Refunded', label: 'Refunded'),
  ];

  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  bool _exporting = false;
  String? _loadError;
  String _statusFilter = '';
  String _paymentFilter = '';
  String _datePreset = 'all';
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
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _buildQueryParams({required int page, required dynamic limit}) {
    final now = DateTime.now();
    String? dateFrom;
    String? dateTo;
    if (_datePreset == 'today') {
      dateFrom = _isoDate(now);
      dateTo = _isoDate(now);
    } else if (_datePreset == '7d') {
      dateFrom = _isoDate(now.subtract(const Duration(days: 6)));
      dateTo = _isoDate(now);
    } else if (_datePreset == '30d') {
      dateFrom = _isoDate(now.subtract(const Duration(days: 29)));
      dateTo = _isoDate(now);
    }

    return {
      'page': page,
      'limit': limit,
      if (_statusFilter.isNotEmpty) 'status': _statusFilter,
      if (_paymentFilter.isNotEmpty) 'payment': _paymentFilter,
      if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
      if (dateFrom != null) 'dateFrom': dateFrom,
      if (dateTo != null) 'dateTo': dateTo,
    };
  }

  Future<void> _load([int? targetPage]) async {
    final pageToLoad = targetPage ?? _page;
    setState(() {
      _loading = true;
      _loadError = null;
      _page = pageToLoad;
    });
    try {
      final res = await ApiClient.instance.dio.get(
        '/admin/orders',
        queryParameters: _buildQueryParams(page: pageToLoad, limit: _pageSize),
      );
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
      final msg = ApiClient.readableError(e);
      if (mounted) {
        setState(() => _loadError = msg);
        showAppToast(context, msg, isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final res = await ApiClient.instance.dio.get(
        '/admin/orders',
        queryParameters: _buildQueryParams(page: 1, limit: 'all'),
      );
      final json = ApiClient.unwrapMap(res);
      final allRows = ((json['data'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (allRows.isEmpty) {
        if (mounted) showAppToast(context, 'No orders available to export.', isError: true);
        return;
      }
      String esc(dynamic v) => '"${v.toString().replaceAll('"', '""')}"';
      final lines = <String>[
        'Order Number,Customer,Email,Phone,Items,Total INR,Payment Method,Payment Status,Order Status,Carrier,Tracking Number,Date',
        ...allRows.map((o) => [
              esc(o['orderNumber'] ?? '#${o['id']}'),
              esc(o['customerName'] ?? 'Guest'),
              esc(o['customerEmail'] ?? ''),
              esc(o['customerPhone'] ?? ''),
              esc(o['lineItemsCount'] ?? o['productsCount'] ?? 1),
              esc(o['totalAmount'] ?? 0),
              esc(o['paymentMethod'] ?? 'COD'),
              esc(o['paymentStatus'] ?? 'Pending'),
              esc(o['orderStatus'] ?? 'Placed'),
              esc(o['carrier'] ?? ''),
              esc(o['trackingNumber'] ?? ''),
              esc(AppConfig.formatDateTime(o['createdAt']?.toString())),
            ].join(',')),
      ];
      downloadTextInBrowser('mababa_orders_${DateTime.now().millisecondsSinceEpoch}.csv', lines.join('\n'));
      if (mounted) showAppToast(context, 'Exported ${allRows.length} order(s) to CSV');
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final safePage = _page.clamp(1, _totalPages);
    final pageItems = _orders;

    final totalCount = (_summary?['total'] as num?)?.toInt() ?? _total;
    final paidCount = (_summary?['paid'] as num?)?.toInt() ?? 0;
    final pendingCount = (_summary?['pending'] as num?)?.toInt() ?? 0;
    final revenue = (_summary?['revenue'] as num?)?.toDouble() ?? 0.0;
    final statusCounts = (_summary?['statusCounts'] as Map?) ?? {};

    return Column(
      children: [
        AdminPageHeader(
          title: 'Orders',
          subtitle: 'Track, fulfill, ship, and manage customer orders.',
          actions: [
            OutlinedButton.icon(
              onPressed: _exporting ? null : _exportCsv,
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(_exporting ? 'Exporting...' : 'Export Filtered CSV'),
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
                    KpiCard(label: 'Filtered Orders', value: '$totalCount', icon: Icons.shopping_bag_outlined, accentColor: AppColors.primary),
                    KpiCard(label: 'Active Paid Orders', value: '$paidCount', icon: Icons.check_circle_outline, accentColor: AppColors.success),
                    KpiCard(label: 'Pending Action', value: '$pendingCount', icon: Icons.schedule_outlined, accentColor: AppColors.warning),
                    KpiCard(label: 'Net Active Value', value: AppConfig.formatInr(revenue), icon: Icons.currency_rupee_rounded, accentColor: AppColors.info),
                  ];
                  return Wrap(spacing: gap, runSpacing: gap, children: cards.map((k) => SizedBox(width: cw, child: k)).toList());
                },
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 300,
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: (_) {
                                setState(() {});
                                _searchDebounce?.cancel();
                                _searchDebounce = Timer(const Duration(milliseconds: 350), () {
                                  if (mounted) _load(1);
                                });
                              },
                              onSubmitted: (_) {
                                _searchDebounce?.cancel();
                                _load(1);
                              },
                              decoration: InputDecoration(
                                hintText: 'Order ID, Name, Email, Phone, AWB or Product...',
                                prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                                suffixIcon: _searchCtrl.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 16),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() {});
                                          _load(1);
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 190,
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
                            width: 180,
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
                          SizedBox(
                            width: 165,
                            child: DropdownButtonFormField<String>(
                              initialValue: _datePreset,
                              decoration: const InputDecoration(labelText: 'Date Range'),
                              items: const [
                                DropdownMenuItem(value: 'all', child: Text('All Time')),
                                DropdownMenuItem(value: 'today', child: Text('Today')),
                                DropdownMenuItem(value: '7d', child: Text('Last 7 Days')),
                                DropdownMenuItem(value: '30d', child: Text('Last 30 Days')),
                              ],
                              onChanged: (v) {
                                setState(() => _datePreset = v ?? 'all');
                                _load(1);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _statusChipDefs.map((chip) {
                            final isSelected = _statusFilter.toLowerCase() == chip.value.toLowerCase();
                            final cnt = chip.value.isEmpty
                                ? ((statusCounts['all'] as num?)?.toInt() ?? totalCount)
                                : ((statusCounts[chip.value] as num?)?.toInt() ?? 0);
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                selected: isSelected,
                                label: Text('${chip.label} ($cnt)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                onSelected: (_) {
                                  setState(() => _statusFilter = chip.value);
                                  _load(1);
                                },
                              ),
                            );
                          }).toList(),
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
                    : _loadError != null
                        ? Padding(
                            padding: const EdgeInsets.all(40),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error_outline_rounded, size: 38, color: AppColors.danger),
                                  const SizedBox(height: 10),
                                  Text(_loadError!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: () => _load(_page),
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Retry Loading Orders'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _orders.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(48),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('No orders match your filter.', style: TextStyle(color: context.colors.textMuted)),
                                      if (_statusFilter.isNotEmpty || _paymentFilter.isNotEmpty || _datePreset != 'all' || _searchCtrl.text.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        OutlinedButton(
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() {
                                              _statusFilter = '';
                                              _paymentFilter = '';
                                              _datePreset = 'all';
                                            });
                                            _load(1);
                                          },
                                          child: const Text('Clear Filters'),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  LayoutBuilder(
                                    builder: (context, tc) {
                                      final minW = tc.maxWidth > 1060 ? tc.maxWidth : 1060.0;
                                      final c = context.colors;
                                      return HorizontalScrollBox(
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(minWidth: minW),
                                          child: DataTable(
                                            columnSpacing: 18,
                                            horizontalMargin: 18,
                                            headingRowHeight: 44,
                                            dataRowMinHeight: 58,
                                            dataRowMaxHeight: 64,
                                            headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                            columns: [
                                              DataColumn(label: Text('ORDER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('CUSTOMER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('ITEMS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('TOTAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('PAYMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('ORDER STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('SHIPMENT / AWB', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                              DataColumn(label: Text('ACTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                            ],
                                            rows: pageItems.map((o) {
                                              final id = o['id'].toString();
                                              final awb = (o['trackingNumber'] ?? '').toString().trim();
                                              final carrier = (o['carrier'] ?? '').toString().trim();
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
                                                  DataCell(awb.isEmpty
                                                      ? Text('Not dispatched', style: TextStyle(fontSize: 11.5, color: c.textMuted))
                                                      : Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Column(
                                                              mainAxisAlignment: MainAxisAlignment.center,
                                                              crossAxisAlignment: CrossAxisAlignment.start,
                                                              children: [
                                                                if (carrier.isNotEmpty)
                                                                  Text(carrier, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                                                                Text(awb, style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: c.primary)),
                                                              ],
                                                            ),
                                                            IconButton(
                                                              icon: Icon(Icons.copy_rounded, size: 13, color: c.textMuted),
                                                              tooltip: 'Copy AWB',
                                                              onPressed: () {
                                                                Clipboard.setData(ClipboardData(text: awb));
                                                                showAppToast(context, 'AWB $awb copied');
                                                              },
                                                            ),
                                                          ],
                                                        )),
                                                  DataCell(Text(AppConfig.formatDateTime(o['createdAt']?.toString()),
                                                      style: TextStyle(fontSize: 11.5, color: c.textMuted))),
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
