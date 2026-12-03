import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/web_interop.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/table_skeleton_loader.dart';
import 'catalog_meta_cache.dart';
import 'product_form_dialog.dart';
import 'products_repository.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const int _pageSize = 7;

  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  List<String> _brands = [];
  Map<String, int>? _summary;

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  int _total = 0;

  int? _categoryFilter;
  String _statusFilter = '';
  String _brandFilter = '';
  String _sortBy = 'newest';
  bool _lowStockOnly = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadPage(1, initial: true);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || _loadingMore || !_hasMore) return;
    if (_scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 250) {
      _loadPage(_page + 1);
    }
  }

  Future<void> _loadCategories() async {
    final snap = await CatalogMetaCache.instance.getMeta();
    if (mounted) {
      setState(() {
        _categories = snap.categories;
        _brands = snap.brands
            .map((b) => (b['name'] ?? '').toString().trim())
            .where((n) => n.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
      });
    }
  }

  Future<void> _loadPage(int pageToLoad, {bool initial = false, bool refresh = false}) async {
    if (initial) {
      setState(() {
        _loading = true;
        _page = 1;
        _hasMore = true;
      });
    } else {
      if (_loadingMore) return;
      setState(() => _loadingMore = true);
    }

    try {
      final res = await ProductsRepository.instance.fetchProducts(
        page: pageToLoad,
        limit: _pageSize,
        categoryId: _categoryFilter,
        search: _searchCtrl.text,
        status: _statusFilter,
        brand: _brandFilter,
        sort: _sortBy,
        lowStockOnly: _lowStockOnly,
        refresh: refresh,
      );

      if (!mounted) return;
      setState(() {
        if (pageToLoad == 1) {
          _products = res.items;
        } else {
          final existing = _products.map((e) => e['id']).toSet();
          _products = [..._products, ...res.items.where((e) => !existing.contains(e['id']))];
        }
        _page = res.page;
        _total = res.total;
        _hasMore = res.page < res.totalPages;
        if (res.summary != null) _summary = res.summary;
      });
    } catch (e) {
      if (mounted) showAppToast(context, 'Error loading products: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _loadPage(1, initial: true);
    });
  }

  Future<void> _openForm({int? productId, int? cloneFromId}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductFormDialog(
        productId: productId,
        cloneFromProductId: cloneFromId,
        categories: _categories,
      ),
    );
    if (result != null && mounted) {
      // Optimistic table patch first for 0ms visual feedback, then refresh summary quietly
      final savedId = (result['id'] as num?)?.toInt();
      setState(() {
        final existingIdx = _products.indexWhere((p) => (p['id'] as num?)?.toInt() == savedId);
        if (existingIdx >= 0) {
          _products[existingIdx] = result;
        } else {
          _products = [result, ..._products];
          _total += 1;
        }
      });
      unawaited(_loadPage(1, initial: false, refresh: true));
    }
  }

  Future<void> _toggleProductStatus(Map<String, dynamic> p) async {
    final id = (p['id'] as num).toInt();
    final cur = (p['status'] ?? 'active').toString().toLowerCase();
    final next = cur == 'active' ? 'draft' : 'active';
    setState(() => p['status'] = next);
    try {
      await ProductsRepository.instance.updateProduct(id, {'status': next});
      if (mounted) showAppToast(context, 'Status changed to ${next.toUpperCase()}');
    } catch (e) {
      if (mounted) {
        setState(() => p['status'] = cur);
        showAppToast(context, 'Failed to toggle status: $e', isError: true);
      }
    }
  }

  Future<void> _deleteSingle(Map<String, dynamic> p) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Product',
      message: 'Are you sure you want to delete "${p['name']}"? This cannot be undone.',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    if (!ok) return;
    try {
      await ProductsRepository.instance.deleteProduct((p['id'] as num).toInt());
      if (mounted) {
        setState(() {
          _products.removeWhere((item) => item['id'] == p['id']);
          _selectedIds.remove((p['id'] as num).toInt());
          _total = (_total - 1).clamp(0, 999999);
        });
        showAppToast(context, 'Product deleted');
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Delete failed: $e', isError: true);
    }
  }

  Future<void> _bulkDelete() async {
    if (_selectedIds.isEmpty) return;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Selected Products',
      message: 'Delete ${_selectedIds.length} selected product(s)?',
      confirmLabel: 'Delete All',
      isDanger: true,
    );
    if (!ok) return;
    try {
      final ids = _selectedIds.toList();
      await ProductsRepository.instance.bulkDelete(ids);
      if (mounted) {
        setState(() {
          _products.removeWhere((p) => _selectedIds.contains((p['id'] as num).toInt()));
          _selectedIds.clear();
        });
        showAppToast(context, '${ids.length} product(s) deleted');
        _loadPage(1, initial: true, refresh: true);
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Bulk delete failed: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandPool = <String>{
      ..._brands,
      ..._products.map((p) => (p['brand'] ?? '').toString().trim()).where((b) => b.isNotEmpty),
    }.toList()
      ..sort();

    final visibleProducts = _brandFilter.isEmpty
        ? List<Map<String, dynamic>>.from(_products)
        : _products.where((p) => (p['brand'] ?? '').toString().trim().toLowerCase() == _brandFilter.toLowerCase()).toList();

    final stats = _summary ??
        {
          'total': _total > 0 ? _total : _products.length,
          'active': _products.where((p) => (p['status'] ?? '').toString().toLowerCase() == 'active').length,
          'drafts': _products.where((p) => (p['status'] ?? '').toString().toLowerCase() == 'draft').length,
          'lowStock': _products.where((p) {
            final st = (p['stock'] as num?)?.toInt() ?? 0;
            final thr = (p['lowStockThreshold'] as num?)?.toInt() ?? 5;
            return st <= thr;
          }).length,
        };

    return Column(
      children: [
        AdminPageHeader(
          title: 'Products',
          subtitle: 'Manage catalog — loads 7 products initially and fetches more on scroll.',
          actions: [
            if (_selectedIds.isNotEmpty)
              ElevatedButton.icon(
                onPressed: _bulkDelete,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: Text('Delete (${_selectedIds.length})'),
              ),
            OutlinedButton.icon(
              onPressed: () => _loadPage(1, initial: true, refresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
            ElevatedButton.icon(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add Product'),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(24),
            children: [
              // Summary KPIs
              LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final cols = w >= 1000 ? 4 : (w >= 600 ? 2 : 1);
                  const gap = 14.0;
                  final cw = (w - gap * (cols - 1)) / cols;
                  final cards = [
                    KpiCard(label: 'Total Catalog', value: '${stats['total']}', icon: Icons.inventory_2_outlined, accentColor: AppColors.primary),
                    KpiCard(label: 'Live Active', value: '${stats['active']}', icon: Icons.check_circle_outline, accentColor: AppColors.success),
                    KpiCard(label: 'Drafts Pending', value: '${stats['drafts']}', icon: Icons.schedule_outlined, accentColor: AppColors.warning),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        setState(() => _lowStockOnly = !_lowStockOnly);
                        _loadPage(1, initial: true);
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: _lowStockOnly
                              ? Border.all(color: AppColors.danger, width: 2)
                              : null,
                        ),
                        child: KpiCard(
                          label: _lowStockOnly ? 'Stock Attention (Filtered)' : 'Stock Attention (Tap to Filter)',
                          value: '${stats['lowStock']}',
                          icon: Icons.warning_amber_rounded,
                          accentColor: (stats['lowStock'] ?? 0) > 0 ? AppColors.danger : AppColors.success,
                        ),
                      ),
                    ),
                  ];
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: cards.map((k) => SizedBox(width: cw, child: k)).toList(),
                  );
                },
              ),
              const SizedBox(height: 18),

              // Filter & Search Toolbar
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
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Search products by name...',
                            prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.colors.textMuted),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<int?>(
                          initialValue: _categoryFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Category'),
                          items: [
                            const DropdownMenuItem<int?>(value: null, child: Text('All Categories')),
                            ..._categories.map((c) => DropdownMenuItem<int?>(
                                  value: (c['id'] as num?)?.toInt(),
                                  child: Text((c['path'] ?? c['name'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                                )),
                          ],
                          onChanged: (v) {
                            setState(() => _categoryFilter = v);
                            _loadPage(1, initial: true);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 155,
                        child: DropdownButtonFormField<String>(
                          initialValue: _statusFilter,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('All Statuses')),
                            DropdownMenuItem(value: 'active', child: Text('Active')),
                            DropdownMenuItem(value: 'draft', child: Text('Draft')),
                            DropdownMenuItem(value: 'archived', child: Text('Archived')),
                          ],
                          onChanged: (v) {
                            setState(() => _statusFilter = v ?? '');
                            _loadPage(1, initial: true);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 175,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('brand-f-${brandPool.length}-$_brandFilter'),
                          initialValue: brandPool.contains(_brandFilter) ? _brandFilter : '',
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Brand'),
                          items: [
                            const DropdownMenuItem(value: '', child: Text('All Brands')),
                            ...brandPool.map((b) => DropdownMenuItem(value: b, child: Text(b, overflow: TextOverflow.ellipsis))),
                          ],
                          onChanged: (v) {
                            setState(() => _brandFilter = v ?? '');
                            _loadPage(1, initial: true);
                          },
                        ),
                      ),
                      SizedBox(
                        width: 175,
                        child: DropdownButtonFormField<String>(
                          initialValue: _sortBy,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Sort By'),
                          items: const [
                            DropdownMenuItem(value: 'newest', child: Text('Newest First')),
                            DropdownMenuItem(value: 'price_asc', child: Text('Price: Low → High')),
                            DropdownMenuItem(value: 'price_desc', child: Text('Price: High → Low')),
                            DropdownMenuItem(value: 'stock_asc', child: Text('Lowest Stock First')),
                          ],
                          onChanged: (v) {
                            setState(() => _sortBy = v ?? 'newest');
                            _loadPage(1, initial: true);
                          },
                        ),
                      ),
                      if (_lowStockOnly)
                        InputChip(
                          avatar: const Icon(Icons.warning_amber_rounded, size: 15, color: AppColors.danger),
                          label: const Text('Low Stock Only', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          onDeleted: () {
                            setState(() => _lowStockOnly = false);
                            _loadPage(1, initial: true);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Products Table Card
              Card(
                clipBehavior: Clip.antiAlias,
                child: _loading
                    ? const TableSkeletonLoader(rows: 6)
                    : _products.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(48),
                            child: Column(
                              children: [
                                Icon(Icons.inventory_2_outlined, size: 40, color: context.colors.textMuted),
                                const SizedBox(height: 10),
                                const Text('No products found', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text('Try clearing search filters or add a new product.',
                                    style: TextStyle(fontSize: 12.5, color: context.colors.textMuted)),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed: () => _openForm(),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('Add Product'),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(
                                builder: (context, tableConstraints) {
                                  final minW = tableConstraints.maxWidth > 900 ? tableConstraints.maxWidth : 900.0;
                                  final c = context.colors;
                                  return HorizontalScrollBox(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minWidth: minW),
                                      child: DataTable(
                                        columnSpacing: 18,
                                        horizontalMargin: 18,
                                        headingRowHeight: 44,
                                        dataRowMinHeight: 64,
                                        dataRowMaxHeight: 72,
                                        headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                        columns: [
                                          DataColumn(
                                            label: Checkbox(
                                              value: visibleProducts.isNotEmpty &&
                                                  visibleProducts.every((p) => _selectedIds.contains((p['id'] as num).toInt())),
                                              onChanged: (checked) {
                                                setState(() {
                                                  if (checked == true) {
                                                    for (final p in visibleProducts) {
                                                      _selectedIds.add((p['id'] as num).toInt());
                                                    }
                                                  } else {
                                                    _selectedIds.clear();
                                                  }
                                                });
                                              },
                                            ),
                                          ),
                                          DataColumn(label: Text('PRODUCT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('CATEGORY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('PRICE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('STOCK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('TYPE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                          DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        ],
                                        rows: visibleProducts.map((p) {
                                          final id = (p['id'] as num).toInt();
                                          final stock = (p['stock'] as num?)?.toInt() ?? 0;
                                          final lowThr = (p['lowStockThreshold'] as num?)?.toInt() ?? 5;
                                          final thumb = AppConfig.cloudinaryThumb(p['image']?.toString());
                                          final isVar = p['isVariableProduct'] == true;
                                          final vCount = (p['variants'] as List?)?.length ?? 0;
                                          final prodSlug = (p['slug'] ?? '').toString().trim();
                                          final storefrontUrl = 'https://www.mababa.store/product/${prodSlug.isNotEmpty ? prodSlug : id}';

                                          return DataRow(
                                            cells: [
                                              DataCell(
                                                Checkbox(
                                                  value: _selectedIds.contains(id),
                                                  onChanged: (v) {
                                                    setState(() {
                                                      if (v == true) {
                                                        _selectedIds.add(id);
                                                      } else {
                                                        _selectedIds.remove(id);
                                                      }
                                                    });
                                                  },
                                                ),
                                              ),
                                              DataCell(
                                                Row(
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius: BorderRadius.circular(8),
                                                      child: thumb.isNotEmpty
                                                          ? Image.network(
                                                              thumb,
                                                              width: 44,
                                                              height: 44,
                                                              fit: BoxFit.cover,
                                                              errorBuilder: (_, __, ___) => _placeholderBox(p['name']),
                                                            )
                                                          : _placeholderBox(p['name']),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    SizedBox(
                                                      width: 240,
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            (p['name'] ?? '').toString(),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                                          ),
                                                          Text(
                                                            'ID #$id${p['sku'] != null ? ' • ${p['sku']}' : ''}',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(fontSize: 11, color: c.textMuted),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              DataCell(Text(
                                                (p['categoryName'] ?? '—').toString(),
                                                style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                                              )),
                                              DataCell(
                                                Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      AppConfig.formatInr(p['price'] as num? ?? 0),
                                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                                    ),
                                                    if (p['mrp'] != null && ((p['mrp'] as num) > (p['price'] as num? ?? 0)))
                                                      Text(
                                                        AppConfig.formatInr(p['mrp'] as num),
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: c.textMuted,
                                                          decoration: TextDecoration.lineThrough,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  '$stock pcs',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: stock <= 0
                                                        ? c.danger
                                                        : (stock <= lowThr ? c.warning : c.success),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                InkWell(
                                                  borderRadius: BorderRadius.circular(999),
                                                  onTap: () => _toggleProductStatus(p),
                                                  child: Tooltip(
                                                    message: 'Tap to toggle Active / Draft',
                                                    child: StatusBadge(status: (p['status'] ?? 'active').toString()),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  isVar ? 'Variable ($vCount)' : 'Single',
                                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary),
                                                ),
                                              ),
                                              DataCell(
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      tooltip: 'Edit Product',
                                                      icon: Icon(Icons.edit_outlined, size: 18, color: c.primary),
                                                      onPressed: () => _openForm(productId: id),
                                                    ),
                                                    IconButton(
                                                      tooltip: 'Clone / Duplicate Product',
                                                      icon: Icon(Icons.copy_all_outlined, size: 18, color: c.textSecondary),
                                                      onPressed: () => _openForm(cloneFromId: id),
                                                    ),
                                                    IconButton(
                                                      tooltip: 'View on Storefront',
                                                      icon: Icon(Icons.open_in_new_rounded, size: 17, color: c.textSecondary),
                                                      onPressed: () => openUrlInBrowser(storefrontUrl),
                                                    ),
                                                    IconButton(
                                                      tooltip: 'Delete Product',
                                                      icon: Icon(Icons.delete_outline, size: 18, color: c.danger),
                                                      onPressed: () => _deleteSingle(p),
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

                              // Infinite Scroll Footer
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceSubtle.withValues(alpha: context.colors.isDark ? 0.5 : 0.65),
                                  border: Border(top: BorderSide(color: context.colors.border)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Showing ${_products.length} of $_total products (7 per scroll batch)',
                                      style: TextStyle(fontSize: 12, color: context.colors.textMuted, fontWeight: FontWeight.w500),
                                    ),
                                    if (_loadingMore)
                                      Row(
                                        children: [
                                          const SizedBox(height: 15, width: 15, child: CircularProgressIndicator(strokeWidth: 2)),
                                          const SizedBox(width: 8),
                                          Text('Loading next 7...', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.primary)),
                                        ],
                                      )
                                    else if (_hasMore)
                                      OutlinedButton(
                                        onPressed: () => _loadPage(_page + 1),
                                        child: const Text('Load More (Next 7)'),
                                      )
                                    else
                                      Text(
                                        '✓ All products loaded',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.colors.success),
                                      ),
                                  ],
                                ),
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

  Widget _placeholderBox(dynamic name) {
    final c = context.colors;
    final ch = (name?.toString().isNotEmpty == true) ? name.toString()[0].toUpperCase() : 'P';
    return Container(
      width: 44,
      height: 44,
      color: c.primarySoft,
      child: Center(
        child: Text(ch, style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
