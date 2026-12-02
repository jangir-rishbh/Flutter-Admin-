import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/status_badge.dart';
import '../products/catalog_meta_cache.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _searchCtrl = TextEditingController();
  String _search = '';
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _brands = [];
  List<Map<String, dynamic>> _variables = [];
  List<Map<String, dynamic>> _attributes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  bool _isMeasurementAttr(Map<String, dynamic> attr) {
    if (attr['isMeasurement'] == true || attr['is_measurement'] == true) return true;
    final key = '${attr['slug'] ?? ''} ${attr['name'] ?? ''}'.toLowerCase();
    return RegExp(r'(chest|shoulder|length|waist|inseam|sleeve|hip|thigh|foot|age|width|height|bust|collar|size|measure)')
        .hasMatch(key);
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiClient.instance.dio.get('/admin/categories'),
        ApiClient.instance.dio.get('/admin/brands'),
        ApiClient.instance.dio.get('/admin/variables'),
        ApiClient.instance.dio.get('/admin/attributes'),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = ((ApiClient.unwrapMap(results[0])['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _brands = ((ApiClient.unwrapMap(results[1])['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _variables = ((ApiClient.unwrapMap(results[2])['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _attributes = ((ApiClient.unwrapMap(results[3])['data'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } catch (e) {
      if (mounted) showAppToast(context, 'Error loading taxonomy: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCategoryDialog({Map<String, dynamic>? cat}) async {
    final nameCtrl = TextEditingController(text: (cat?['name'] ?? '').toString());
    final slugCtrl = TextEditingController(text: (cat?['slug'] ?? '').toString());
    int? parentId = (cat?['parentId'] as num?)?.toInt();
    bool isActive = cat?['isActive'] != false;
    bool showOnHome = cat?['showOnHome'] == true;
    final selectedVarIds = Set<int>.from(((cat?['variableIds'] as List?) ?? []).map((e) => (e as num).toInt()));
    final selectedAttrIds = Set<int>.from(((cat?['attributeIds'] as List?) ?? []).map((e) => (e as num).toInt()));

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(cat == null ? 'Add Category' : 'Edit Category #${cat['id']}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Category Name *')),
                  const SizedBox(height: 10),
                  TextField(controller: slugCtrl, decoration: const InputDecoration(labelText: 'Slug (optional)')),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: _categories.any((c) => c['id'] == parentId && c['id'] != cat?['id']) ? parentId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Parent Category'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('None (Root Category)')),
                      ..._categories.where((c) => c['id'] != cat?['id']).map((c) => DropdownMenuItem<int?>(
                            value: (c['id'] as num).toInt(),
                            child: Text((c['path'] ?? c['name']).toString(), overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setDlg(() => parentId = v),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Active', style: TextStyle(fontSize: 13)),
                          value: isActive,
                          onChanged: (v) => setDlg(() => isActive = v),
                        ),
                      ),
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show on Home', style: TextStyle(fontSize: 13)),
                          value: showOnHome,
                          onChanged: (v) => setDlg(() => showOnHome = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Assigned Variables:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _variables.map((v) {
                      final vid = (v['id'] as num).toInt();
                      final sel = selectedVarIds.contains(vid);
                      return FilterChip(
                        label: Text((v['name'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
                        selected: sel,
                        onSelected: (on) => setDlg(() => on ? selectedVarIds.add(vid) : selectedVarIds.remove(vid)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Assigned Attributes (Specs):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _attributes.where((a) => !_isMeasurementAttr(a)).map((a) {
                      final aid = (a['id'] as num).toInt();
                      final sel = selectedAttrIds.contains(aid);
                      return FilterChip(
                        label: Text((a['name'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
                        selected: sel,
                        onSelected: (on) => setDlg(() => on ? selectedAttrIds.add(aid) : selectedAttrIds.remove(aid)),
                      );
                    }).toList(),
                  ),
                  if (_attributes.any(_isMeasurementAttr)) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.straighten_rounded, size: 15, color: AppColors.primary),
                              SizedBox(width: 6),
                              Text(
                                'Size Table Measurements (Size Chart Columns)',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Select measurement columns shown when adding garment size rows in this category.',
                            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _attributes.where(_isMeasurementAttr).map((a) {
                              final aid = (a['id'] as num).toInt();
                              final sel = selectedAttrIds.contains(aid);
                              return FilterChip(
                                label: Text((a['name'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
                                selected: sel,
                                onSelected: (on) => setDlg(() => on ? selectedAttrIds.add(aid) : selectedAttrIds.remove(aid)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final payload = {
                  'name': nameCtrl.text.trim(),
                  if (slugCtrl.text.trim().isNotEmpty) 'slug': slugCtrl.text.trim(),
                  'parentId': parentId,
                  'isActive': isActive,
                  'showOnHome': showOnHome,
                  'variableIds': selectedVarIds.toList(),
                  'attributeIds': selectedAttrIds.toList(),
                };
                try {
                  if (cat == null) {
                    await ApiClient.instance.dio.post('/admin/categories', data: payload);
                  } else {
                    await ApiClient.instance.dio.put('/admin/categories/${cat['id']}', data: payload);
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) showAppToast(ctx, e.toString(), isError: true);
                }
              },
              child: const Text('Save Category'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      CatalogMetaCache.instance.invalidate();
      showAppToast(context, cat == null ? 'Category created' : 'Category updated');
      _loadAll();
    }
  }

  Future<void> _deleteCategory(Map<String, dynamic> cat) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Category',
      message: 'Delete "${cat['name']}"?',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    if (!ok) return;
    try {
      final res = await ApiClient.instance.dio.delete('/admin/categories/${cat['id']}');
      ApiClient.unwrapMap(res);
      CatalogMetaCache.instance.invalidate();
      if (mounted) {
        showAppToast(context, 'Category deleted');
        _loadAll();
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    }
  }

  Future<void> _openBrandDialog({Map<String, dynamic>? brand}) async {
    final nameCtrl = TextEditingController(text: (brand?['name'] ?? '').toString());
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(brand == null ? 'Add Brand' : 'Edit Brand'),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Brand Name')),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                if (brand == null) {
                  await ApiClient.instance.dio.post('/admin/brands', data: {'name': nameCtrl.text.trim(), 'isActive': true});
                } else {
                  await ApiClient.instance.dio.put('/admin/brands/${brand['id']}', data: {'name': nameCtrl.text.trim()});
                }
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) showAppToast(ctx, e.toString(), isError: true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      CatalogMetaCache.instance.invalidate();
      showAppToast(context, 'Brand saved');
      _loadAll();
    }
  }

  Future<void> _deleteBrand(Map<String, dynamic> brand) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Brand',
      message: 'Delete brand "${brand['name']}"?',
      confirmLabel: 'Delete',
      isDanger: true,
    );
    if (!ok) return;
    try {
      final res = await ApiClient.instance.dio.delete('/admin/brands/${brand['id']}');
      ApiClient.unwrapMap(res);
      CatalogMetaCache.instance.invalidate();
      if (mounted) {
        showAppToast(context, 'Brand deleted');
        _loadAll();
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final filteredCats = q.isEmpty
        ? _categories
        : _categories.where((c) {
            final hay = '${c['name'] ?? ''} ${c['path'] ?? ''} ${c['slug'] ?? ''}'.toLowerCase();
            return hay.contains(q);
          }).toList();
    final filteredBrands = q.isEmpty
        ? _brands
        : _brands.where((b) {
            final hay = '${b['name'] ?? ''} ${b['slug'] ?? ''}'.toLowerCase();
            return hay.contains(q);
          }).toList();

    return Column(
      children: [
        AdminPageHeader(
          title: 'Categories & Brands',
          subtitle: 'Manage 3-level product taxonomy, brand directory, size chart measurements & mappings.',
          actions: [
            OutlinedButton.icon(onPressed: _loadAll, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh')),
            ElevatedButton.icon(
              onPressed: () => _tabCtrl.index == 0 ? _openCategoryDialog() : _openBrandDialog(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add New'),
            ),
          ],
        ),
        Container(
          color: context.colors.surface,
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 8),
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: _tabCtrl,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: context.colors.primary,
                  unselectedLabelColor: context.colors.textMuted,
                  indicatorColor: context.colors.primary,
                  tabs: [
                    Tab(text: 'Categories (${filteredCats.length})'),
                    Tab(text: 'Brands (${filteredBrands.length})'),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: 'Search categories or brands...',
                    prefixIcon: const Icon(Icons.search, size: 17),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: filteredCats.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final c = filteredCats[i];
                        final cols = context.colors;
                        final lvl = ((c['level'] as num?)?.toInt() ?? 1) - 1;
                        return Card(
                          child: ListTile(
                            contentPadding: EdgeInsets.fromLTRB(16.0 + lvl * 20, 8, 16, 8),
                            leading: CircleAvatar(
                              backgroundColor: cols.primarySoft,
                              child: Text('${c['id']}', style: TextStyle(color: cols.primary, fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                            title: Text((c['path'] ?? c['name']).toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            subtitle: Text(
                              '${c['products'] ?? 0} products • ${c['children'] ?? 0} subcategories • Slug: ${c['slug']}',
                              style: TextStyle(fontSize: 12, color: cols.textMuted),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(status: c['isActive'] == true ? 'Active' : 'Inactive'),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, size: 18, color: cols.primary),
                                  onPressed: () => _openCategoryDialog(cat: c),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, size: 18, color: cols.danger),
                                  onPressed: () => _deleteCategory(c),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    ListView.separated(
                      padding: const EdgeInsets.all(24),
                      itemCount: filteredBrands.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final b = filteredBrands[i];
                        final cols = context.colors;
                        return Card(
                          child: ListTile(
                            title: Text((b['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('Slug: ${b['slug']}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(status: b['isActive'] == true ? 'Active' : 'Inactive'),
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, size: 18, color: cols.primary),
                                  onPressed: () => _openBrandDialog(brand: b),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, size: 18, color: cols.danger),
                                  onPressed: () => _deleteBrand(b),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
