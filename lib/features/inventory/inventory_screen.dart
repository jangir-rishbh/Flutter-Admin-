import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/table_pagination_footer.dart';
import '../../shared/widgets/table_skeleton_loader.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const int _pageSize = 25;
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _lowStockOnly = false;
  int _page = 1;
  int _total = 0;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({int? page}) async {
    final targetPage = page ?? _page;
    setState(() {
      _loading = true;
      _page = targetPage;
    });
    try {
      final res = await ApiClient.instance.dio.get('/admin/inventory', queryParameters: {
        'page': targetPage,
        'limit': _pageSize,
        if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
        if (_lowStockOnly) 'lowStockOnly': 'true',
      });
      final json = ApiClient.unwrapMap(res);
      final data = json['data'] as Map<String, dynamic>? ?? {};
      final raw = (data['items'] as List?) ?? [];
      if (mounted) {
        setState(() {
          _items = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _total = (data['total'] as num?)?.toInt() ?? _items.length;
          _totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
          _page = (data['page'] as num?)?.toInt() ?? targetPage;
        });
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load inventory: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _quickStepStock(Map<String, dynamic> item, int delta) async {
    final cur = (item['stock'] as num?)?.toInt() ?? 0;
    final next = (cur + delta).clamp(0, 999999);
    final thresh = (item['threshold'] as num?)?.toInt() ?? 5;
    setState(() {
      item['stock'] = next;
      item['isOutOfStock'] = next <= 0;
      item['isLowStock'] = next <= thresh;
    });
    try {
      await ApiClient.instance.dio.post('/admin/inventory/update', data: {
        'sizeId': item['sizeId'],
        'variantId': item['variantId'],
        'productId': item['productId'],
        'stock': next,
        'threshold': thresh,
      });
    } catch (e) {
      if (mounted) {
        setState(() => item['stock'] = cur);
        showAppToast(context, e.toString(), isError: true);
      }
    }
  }

  Future<void> _editStockDialog(Map<String, dynamic> item) async {
    final stockCtrl = TextEditingController(text: (item['stock'] ?? 0).toString());
    final threshCtrl = TextEditingController(text: (item['threshold'] ?? 5).toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Stock — ${item['productName']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Variant: ${item['variantName']} (${item['sku']})', style: TextStyle(fontSize: 12, color: ctx.colors.textMuted)),
            const SizedBox(height: 14),
            TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock Quantity')),
            const SizedBox(height: 12),
            TextField(controller: threshCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Low Stock Threshold')),
          ],
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiClient.instance.dio.post('/admin/inventory/update', data: {
                  'sizeId': item['sizeId'],
                  'variantId': item['variantId'],
                  'productId': item['productId'],
                  'stock': int.tryParse(stockCtrl.text) ?? 0,
                  'threshold': int.tryParse(threshCtrl.text) ?? 5,
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) showAppToast(ctx, e.toString(), isError: true);
              }
            },
            child: const Text('Save Stock'),
          ),
        ],
      ),
    );
    if (saved == true) {
      showAppToast(context, 'Stock updated');
      _load(page: _page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowCount = _items.where((i) => i['isLowStock'] == true).length;
    final outCount = _items.where((i) => i['isOutOfStock'] == true).length;

    return Column(
      children: [
        AdminPageHeader(
          title: 'Inventory',
          subtitle: 'Real-time SKU stock levels across all products, variants & sizes.',
          actions: [
            OutlinedButton.icon(
              onPressed: () => _load(page: _page),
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
                  final cols = w >= 860 ? 3 : 1;
                  const gap = 14.0;
                  final cw = (w - gap * (cols - 1)) / cols;
                  final cards = [
                    KpiCard(label: 'Total Tracked SKUs', value: '$_total', icon: Icons.qr_code_2_rounded, accentColor: AppColors.primary),
                    KpiCard(label: 'Low Stock (Page)', value: '$lowCount', icon: Icons.warning_amber_rounded, accentColor: AppColors.warning),
                    KpiCard(label: 'Out of Stock (Page)', value: '$outCount', icon: Icons.error_outline_rounded, accentColor: AppColors.danger),
                  ];
                  return Wrap(spacing: gap, runSpacing: gap, children: cards.map((k) => SizedBox(width: cw, child: k)).toList());
                },
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 300,
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (_) => _load(page: 1),
                          decoration: InputDecoration(
                            hintText: 'Search product, SKU, or variant...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 16), onPressed: () => _load(page: 1)),
                          ),
                        ),
                      ),
                      FilterChip(
                        label: const Text('Low Stock Only'),
                        selected: _lowStockOnly,
                        selectedColor: context.colors.dangerSoft,
                        onSelected: (v) {
                          setState(() => _lowStockOnly = v);
                          _load(page: 1);
                        },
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
                    : _items.isEmpty
                        ? const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No inventory rows found.')))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(
                                builder: (context, tc) {
                                  final minW = tc.maxWidth > 940 ? tc.maxWidth : 940.0;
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
                                          DataColumn(label: Text('PRODUCT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('VARIANT / SIZE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('SKU', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('PRICE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('STOCK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('QUICK ADJUST', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        ],
                                        rows: _items.map((it) {
                                          final stock = (it['stock'] as num?)?.toInt() ?? 0;
                                          final out = it['isOutOfStock'] == true;
                                          final low = it['isLowStock'] == true;
                                          return DataRow(
                                            cells: [
                                              DataCell(SizedBox(
                                                width: 220,
                                                child: Text((it['productName'] ?? '').toString(),
                                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                              )),
                                              DataCell(Text((it['variantName'] ?? 'Standard').toString(), style: const TextStyle(fontSize: 12.5))),
                                              DataCell(Text((it['sku'] ?? '—').toString(),
                                                  style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: c.textSecondary))),
                                              DataCell(Text(AppConfig.formatInr(it['price'] as num? ?? 0), style: const TextStyle(fontWeight: FontWeight.w700))),
                                              DataCell(Text(
                                                '$stock pcs',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: out ? c.danger : (low ? c.warning : c.success),
                                                ),
                                              )),
                                              DataCell(StatusBadge(status: out ? 'Out of Stock' : (low ? 'Low Stock' : 'Active'))),
                                              DataCell(
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      tooltip: 'Decrease by 1',
                                                      visualDensity: VisualDensity.compact,
                                                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                                                      onPressed: stock > 0 ? () => _quickStepStock(it, -1) : null,
                                                    ),
                                                    IconButton(
                                                      tooltip: 'Increase by 1',
                                                      visualDensity: VisualDensity.compact,
                                                      icon: Icon(Icons.add_circle_outline, size: 18, color: c.primary),
                                                      onPressed: () => _quickStepStock(it, 1),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    OutlinedButton(
                                                      onPressed: () => _editStockDialog(it),
                                                      child: const Text('Edit'),
                                                    ),
                                                  ],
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
                                page: _page,
                                totalPages: _totalPages,
                                totalItems: _total,
                                currentCount: _items.length,
                                itemLabel: 'SKUs',
                                onPrev: () => _load(page: (_page - 1).clamp(1, _totalPages)),
                                onNext: () => _load(page: (_page + 1).clamp(1, _totalPages)),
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
