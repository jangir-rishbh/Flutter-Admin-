import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/status_badge.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _lowStockOnly = false;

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

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/inventory', queryParameters: {
        'limit': 100,
        if (_searchCtrl.text.trim().isNotEmpty) 'search': _searchCtrl.text.trim(),
        if (_lowStockOnly) 'lowStockOnly': 'true',
      });
      final json = ApiClient.unwrapMap(res);
      final raw = (json['data']?['items'] as List?) ?? [];
      if (mounted) {
        setState(() => _items = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load inventory: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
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
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminPageHeader(
          title: 'Inventory',
          subtitle: 'Real-time SKU stock levels across all products, variants & sizes.',
          actions: [
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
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
                          onSubmitted: (_) => _load(),
                          decoration: InputDecoration(
                            hintText: 'Search product, SKU, or variant...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward, size: 16), onPressed: _load),
                          ),
                        ),
                      ),
                      FilterChip(
                        label: const Text('Low Stock Only'),
                        selected: _lowStockOnly,
                        selectedColor: context.colors.dangerSoft,
                        onSelected: (v) {
                          setState(() => _lowStockOnly = v);
                          _load();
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
                    ? const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
                    : _items.isEmpty
                        ? const Padding(padding: EdgeInsets.all(48), child: Center(child: Text('No inventory rows found.')))
                        : LayoutBuilder(
                            builder: (context, tc) {
                              final minW = tc.maxWidth > 920 ? tc.maxWidth : 920.0;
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
                                      DataColumn(label: Text('UPDATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                    ],
                                    rows: _items.map((it) {
                                      final stock = (it['stock'] as num?)?.toInt() ?? 0;
                                      final out = it['isOutOfStock'] == true;
                                      final low = it['isLowStock'] == true;
                                      return DataRow(
                                        cells: [
                                          DataCell(SizedBox(
                                            width: 240,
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
                                        OutlinedButton(
                                          onPressed: () => _editStockDialog(it),
                                          child: const Text('Adjust Stock'),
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
              ),
            ],
          ),
        ),
      ],
    );
  }
}
