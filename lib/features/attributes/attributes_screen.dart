import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/status_badge.dart';
import '../products/catalog_meta_cache.dart';

class AttributesScreen extends StatefulWidget {
  const AttributesScreen({super.key});

  @override
  State<AttributesScreen> createState() => _AttributesScreenState();
}

class _AttributesScreenState extends State<AttributesScreen> {
  List<Map<String, dynamic>> _attributes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/attributes');
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _attributes = ((json['data'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load attributes: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    final nameCtrl = TextEditingController();
    final valsCtrl = TextEditingController();
    String scope = 'product';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Product Attribute'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Attribute Name (e.g. Fabric)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: scope,
                  decoration: const InputDecoration(labelText: 'Scope'),
                  items: const [
                    DropdownMenuItem(value: 'product', child: Text('Product Specification')),
                    DropdownMenuItem(value: 'variant', child: Text('Variant Level')),
                  ],
                  onChanged: (v) => setDlg(() => scope = v ?? 'product'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valsCtrl,
                  decoration: const InputDecoration(labelText: 'Values (comma-separated)', hintText: 'Cotton, Linen, Silk'),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final vals = valsCtrl.text
                    .split(',')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .map((s) => {'label': s})
                    .toList();
                try {
                  await ApiClient.instance.dio.post('/admin/attributes', data: {
                    'name': nameCtrl.text.trim(),
                    'scope': scope,
                    'values': vals,
                  });
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (ctx.mounted) showAppToast(ctx, e.toString(), isError: true);
                }
              },
              child: const Text('Create Attribute'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      CatalogMetaCache.instance.invalidate();
      showAppToast(context, 'Attribute created');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminPageHeader(
          title: 'Product Attributes',
          subtitle: 'Specifications like Fabric, Fit, Pattern, Sleeve & Neck types.',
          actions: [
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh')),
            ElevatedButton.icon(onPressed: _openCreateDialog, icon: const Icon(Icons.add, size: 16), label: const Text('Add Attribute')),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: _attributes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final a = _attributes[i];
                    final vals = (a['values'] as List?) ?? [];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Text((a['name'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 10),
                                    StatusBadge(status: (a['scope'] ?? 'product').toString()),
                                  ],
                                ),
                                Text('${vals.length} options', style: TextStyle(fontSize: 12, color: context.colors.textMuted)),
                              ],
                            ),
                            if (vals.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: vals
                                    .map((v) => Chip(
                                          label: Text((v['label'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
                                          visualDensity: VisualDensity.compact,
                                        ))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
