import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/status_badge.dart';
import '../products/catalog_meta_cache.dart';

class _FormValueItem {
  final String id;
  final TextEditingController labelCtrl;
  final TextEditingController valueCtrl;
  bool slugEditedManually;

  _FormValueItem({
    String? id,
    String label = '',
    String? value,
  })  : id = id ?? 'val-${DateTime.now().microsecondsSinceEpoch}-${label.hashCode}',
        labelCtrl = TextEditingController(text: label),
        valueCtrl = TextEditingController(
          text: (value != null && value.isNotEmpty)
              ? value
              : label.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-'),
        ),
        slugEditedManually = false;

  void dispose() {
    labelCtrl.dispose();
    valueCtrl.dispose();
  }
}

class VariablesScreen extends StatefulWidget {
  const VariablesScreen({super.key});

  @override
  State<VariablesScreen> createState() => _VariablesScreenState();
}

class _VariablesScreenState extends State<VariablesScreen> {
  List<Map<String, dynamic>> _variables = [];
  bool _loading = true;
  bool _saving = false;

  // Inline Create/Edit Form State (Exact Next.js 5-field workflow)
  bool _showForm = false;
  String? _editingId;
  final _nameCtrl = TextEditingController();
  String _variableType = 'size'; // size | color | pack | custom
  String _displayType = 'buttons'; // buttons | dropdown
  bool _isActive = true;
  List<_FormValueItem> _items = [];

  // Bulk Add State
  bool _showBulkAdd = false;
  final _bulkCtrl = TextEditingController();

  bool get _isEditing => _editingId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bulkCtrl.dispose();
    _disposeItems();
    super.dispose();
  }

  void _disposeItems() {
    for (final it in _items) {
      it.dispose();
    }
    _items = [];
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/variables');
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() {
          _variables = ((json['data'] as List?) ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        });
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _resetForm() {
    _disposeItems();
    _nameCtrl.clear();
    _bulkCtrl.clear();
    setState(() {
      _editingId = null;
      _variableType = 'size';
      _displayType = 'buttons';
      _isActive = true;
      _items = [_FormValueItem()];
      _showForm = false;
      _showBulkAdd = false;
    });
  }

  void _openAddForm() {
    _disposeItems();
    _nameCtrl.clear();
    _bulkCtrl.clear();
    setState(() {
      _editingId = null;
      _variableType = 'size';
      _displayType = 'buttons';
      _isActive = true;
      _items = ['S', 'M', 'L', 'XL', 'XXL'].map((s) => _FormValueItem(label: s)).toList();
      _showForm = true;
      _showBulkAdd = false;
    });
  }

  void _openEditForm(Map<String, dynamic> v) {
    _disposeItems();
    _nameCtrl.text = (v['name'] ?? '').toString();
    _bulkCtrl.clear();

    final rawType = (v['variableType'] ?? v['variable_type'] ?? 'size').toString().toLowerCase();
    String cleanType = 'size';
    if (rawType == 'colour' || rawType == 'color') {
      cleanType = 'color';
    } else if (rawType == 'pack' || rawType == 'combo') {
      cleanType = 'pack';
    } else if (rawType == 'custom' || rawType == 'material' || rawType == 'fit') {
      cleanType = 'custom';
    }

    final rawDisp = (v['displayType'] ?? v['display_type'] ?? 'buttons').toString().toLowerCase();
    final cleanDisp = rawDisp == 'dropdown' ? 'dropdown' : 'buttons';
    final rawVals = (v['values'] as List?) ?? [];

    setState(() {
      _editingId = v['id'].toString();
      _variableType = cleanType;
      _displayType = cleanDisp;
      _isActive = (v['isActive'] ?? v['is_active'] ?? true) == true;
      _items = rawVals.isNotEmpty
          ? rawVals.whereType<Map>().map((m) {
              final lbl = (m['label'] ?? '').toString();
              final val = (m['value'] ?? lbl.toLowerCase()).toString();
              return _FormValueItem(
                id: m['id']?.toString(),
                label: lbl,
                value: val,
              )..slugEditedManually = val != lbl.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
            }).toList()
          : [_FormValueItem()];
      _showForm = true;
      _showBulkAdd = false;
    });
  }

  void _onTypeChanged(String newType) {
    setState(() {
      _variableType = newType;
      if (!_isEditing) {
        _disposeItems();
        if (newType == 'color') {
          _displayType = 'buttons';
          _items = ['Black', 'White', 'Navy Blue', 'Red'].map((s) => _FormValueItem(label: s)).toList();
        } else if (newType == 'size') {
          _displayType = 'buttons';
          _items = ['S', 'M', 'L', 'XL', 'XXL'].map((s) => _FormValueItem(label: s)).toList();
        } else if (newType == 'pack') {
          _displayType = 'buttons';
          _items = ['Single Piece', 'Pack of 2', 'Pack of 3', 'Pack of 4']
              .map((s) => _FormValueItem(label: s))
              .toList();
        } else {
          _displayType = 'dropdown';
          _items = [_FormValueItem()];
        }
      }
    });
  }

  void _addValueItem() {
    setState(() => _items.add(_FormValueItem()));
  }

  void _removeValueItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      final removed = _items.removeAt(index);
      removed.dispose();
    });
  }

  void _moveItem(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _items.length) return;
    setState(() {
      final temp = _items[index];
      _items[index] = _items[target];
      _items[target] = temp;
    });
  }

  void _handleBulkAdd() {
    final raw = _bulkCtrl.text.trim();
    if (raw.isEmpty) return;
    final parts = raw
        .split(RegExp(r'[\n,]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;

    final newItems = parts.map((p) => _FormValueItem(label: p)).toList();
    setState(() {
      if (_items.length == 1 && _items.first.labelCtrl.text.trim().isEmpty) {
        _disposeItems();
        _items = newItems;
      } else {
        _items.addAll(newItems);
      }
      _bulkCtrl.clear();
      _showBulkAdd = false;
    });
    showAppToast(context, 'Added ${newItems.length} values!');
  }

  Future<void> _saveVariable() async {
    final trimmedName = _nameCtrl.text.trim();
    if (trimmedName.isEmpty) {
      showAppToast(context, 'Variable name is required.', isError: true);
      return;
    }

    final filledValues = <Map<String, dynamic>>[];
    for (int i = 0; i < _items.length; i++) {
      final lbl = _items[i].labelCtrl.text.trim();
      if (lbl.isEmpty) continue;
      final slug = _items[i].valueCtrl.text.trim();
      filledValues.add({
        'label': lbl,
        'value': slug.isNotEmpty ? slug : lbl.toLowerCase().replaceAll(RegExp(r'\s+'), '-'),
        'colorHex': null,
        'sortOrder': filledValues.length,
      });
    }

    if (filledValues.isEmpty) {
      showAppToast(context, 'At least one valid value is required.', isError: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = {
        'name': trimmedName,
        'variableType': _variableType,
        'unitSystem': null,
        'displayType': _displayType,
        'isActive': _isActive,
        'values': filledValues,
      };

      if (_isEditing) {
        await ApiClient.instance.dio.put('/admin/variables/$_editingId', data: payload);
        if (mounted) showAppToast(context, 'Variable "$trimmedName" updated successfully.');
      } else {
        await ApiClient.instance.dio.post('/admin/variables', data: payload);
        if (mounted) showAppToast(context, 'Variable "$trimmedName" created successfully.');
      }
      CatalogMetaCache.instance.invalidate();
      if (mounted) {
        _resetForm();
        _load();
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteVariable(Map<String, dynamic> v) async {
    final name = (v['name'] ?? '').toString();
    final count = (v['categoriesUsedCount'] ?? v['categories_used_count'] as num?)?.toInt() ?? 0;
    final msg = count > 0
        ? 'Warning: Variable "$name" is currently assigned to $count categories. Deleting it may affect product variants in those categories. Proceed?'
        : 'Are you sure you want to delete variable "$name"?';

    final ok = await showConfirmDialog(
      context,
      title: 'Delete Variable',
      message: msg,
      confirmLabel: 'Delete',
      isDanger: true,
    );
    if (!ok) return;

    try {
      await ApiClient.instance.dio.delete('/admin/variables/${v['id']}');
      CatalogMetaCache.instance.invalidate();
      if (mounted) {
        showAppToast(context, 'Variable "$name" deleted.');
        _load();
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    }
  }

  ({String label, Color bg, Color fg}) _typeBadgeStyle(BuildContext context, String rawType) {
    final c = context.colors;
    final t = rawType.toLowerCase();
    if (t == 'color' || t == 'colour') {
      return (label: 'COLOUR', bg: c.dangerSoft, fg: c.danger);
    }
    if (t == 'pack' || t == 'combo') {
      return (label: 'PACK OF', bg: c.successSoft, fg: c.success);
    }
    if (t == 'custom' || t == 'material' || t == 'fit') {
      return (label: 'CUSTOM', bg: c.infoSoft, fg: c.info);
    }
    return (label: 'SIZE', bg: c.primarySoft, fg: c.primary);
  }

  Widget _buildInlineForm(BuildContext context) {
    final c = context.colors;
    final typeLabelUpper = _variableType == 'pack' ? 'PACK OF' : _variableType.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.primary.withValues(alpha: 0.45), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Form Header
          Row(
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.tune_rounded, size: 18, color: c.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEditing ? 'Edit Variable: ${_nameCtrl.text}' : 'Create New Catalog Variable',
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.textPrimary),
                    ),
                    Text(
                      'Define variable name, type, display controls, and values.',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close form',
                onPressed: _resetForm,
                icon: Icon(Icons.close, color: c.textMuted),
              ),
            ],
          ),
          const Divider(height: 26),

          // Top 4 Fields Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 820
                  ? 4
                  : (constraints.maxWidth >= 500 ? 2 : 1);
              const gap = 14.0;
              final fieldW = (constraints.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: fieldW,
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Variable Name *',
                        hintText: 'e.g. Size, Colour, Pack Size',
                      ),
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('vt-$_variableType'),
                      initialValue: _variableType,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Variable Type *'),
                      items: const [
                        DropdownMenuItem(value: 'size', child: Text('Size')),
                        DropdownMenuItem(value: 'color', child: Text('Colour')),
                        DropdownMenuItem(value: 'pack', child: Text('Pack of')),
                        DropdownMenuItem(value: 'custom', child: Text('Custom')),
                      ],
                      onChanged: (v) {
                        if (v != null) _onTypeChanged(v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('dt-$_displayType'),
                      initialValue: _displayType,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Display Type'),
                      items: const [
                        DropdownMenuItem(value: 'buttons', child: Text('Buttons / Chips')),
                        DropdownMenuItem(value: 'dropdown', child: Text('Dropdown')),
                      ],
                      onChanged: (v) => setState(() => _displayType = v ?? 'buttons'),
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: DropdownButtonFormField<bool>(
                      key: ValueKey('act-$_isActive'),
                      initialValue: _isActive,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: true, child: Text('Active')),
                        DropdownMenuItem(value: false, child: Text('Inactive')),
                      ],
                      onChanged: (v) => setState(() => _isActive = v ?? true),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // 5. Variable Values Manager Box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surfaceSubtle.withValues(alpha: c.isDark ? 0.55 : 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'VARIABLE VALUES (${_items.length})',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.textPrimary),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: c.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                typeLabelUpper,
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c.primary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Add, edit, delete, and reorder values using the arrow buttons.',
                          style: TextStyle(fontSize: 11.5, color: c.textMuted),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => setState(() => _showBulkAdd = !_showBulkAdd),
                          icon: const Icon(Icons.description_outlined, size: 15),
                          label: Text(_showBulkAdd ? 'Close Bulk Add' : 'Bulk Add / Paste'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _addValueItem,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Value'),
                        ),
                      ],
                    ),
                  ],
                ),

                if (_showBulkAdd) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.primary.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          children: [
                            Text('Bulk Paste / Add Values:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textPrimary)),
                            Text('Comma or newline-separated (e.g. S, M, L, XL)', style: TextStyle(fontSize: 11, color: c.textMuted)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _bulkCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            hintText: 'e.g. S, M, L, XL, XXL, 3XL OR 28, 30, 32, 34',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => setState(() => _showBulkAdd = false),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _handleBulkAdd,
                              child: const Text('+ Add All Values'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Values List Rows
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return Container(
                        key: ValueKey('val-row-${item.id}'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: c.border),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Move Up',
                              visualDensity: VisualDensity.compact,
                              onPressed: index == 0 ? null : () => _moveItem(index, -1),
                              icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                            ),
                            IconButton(
                              tooltip: 'Move Down',
                              visualDensity: VisualDensity.compact,
                              onPressed: index == _items.length - 1 ? null : () => _moveItem(index, 1),
                              icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                            ),
                            SizedBox(
                              width: 28,
                              child: Text(
                                '#${index + 1}',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textMuted),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: item.labelCtrl,
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: _variableType == 'color'
                                      ? 'Color Name (e.g. Black, Navy Blue)'
                                      : (_variableType == 'size'
                                          ? 'Size Label (e.g. S, 32, UK 8)'
                                          : 'Value Label'),
                                ),
                                onChanged: (val) {
                                  if (!item.slugEditedManually) {
                                    item.valueCtrl.text =
                                        val.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: item.valueCtrl,
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  hintText: 'Identifier / Slug',
                                ),
                                onChanged: (_) => item.slugEditedManually = true,
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Delete Value',
                              onPressed: _items.length <= 1 ? null : () => _removeValueItem(index),
                              icon: Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: _items.length <= 1 ? c.textLight : c.danger,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Form Footer Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: _saving ? null : _resetForm,
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _saving ? null : _saveVariable,
                child: Text(_saving ? 'Saving...' : (_isEditing ? 'Update Variable' : 'Save Variable')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          title: 'Catalog Variables',
          subtitle: 'Manage variant dimensions (Size, Colour, Pack of, Custom) that define product SKUs and inventory.',
          actions: [
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
            if (!_showForm)
              ElevatedButton.icon(
                onPressed: _openAddForm,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add Variable'),
              ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (_showForm) _buildInlineForm(context),

                    // Variables List Table Card (Full-Width)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: _variables.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(48),
                              child: Column(
                                children: [
                                  Icon(Icons.tune_outlined, size: 40, color: c.textMuted),
                                  const SizedBox(height: 10),
                                  const Text('No catalog variables defined yet',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text('Add Size, Colour, or Pack variables to assign to categories.',
                                      style: TextStyle(fontSize: 12.5, color: c.textMuted)),
                                  const SizedBox(height: 14),
                                  ElevatedButton.icon(
                                    onPressed: _openAddForm,
                                    icon: const Icon(Icons.add, size: 16),
                                    label: const Text('Add Variable'),
                                  ),
                                ],
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, tc) {
                                final minW = tc.maxWidth > 940 ? tc.maxWidth : 940.0;
                                return HorizontalScrollBox(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(minWidth: minW),
                                    child: DataTable(
                                      columnSpacing: 20,
                                      horizontalMargin: 20,
                                      headingRowHeight: 44,
                                      dataRowMinHeight: 62,
                                      dataRowMaxHeight: 92,
                                      headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                      columns: [
                                        DataColumn(label: Text('VARIABLE NAME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        DataColumn(label: Text('VALUES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        DataColumn(label: Text('COUNT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        DataColumn(label: Text('CATEGORIES USED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                        DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textMuted))),
                                      ],
                                      rows: _variables.map((v) {
                                        final badge = _typeBadgeStyle(
                                          context,
                                          (v['variableType'] ?? v['variable_type'] ?? 'size').toString(),
                                        );
                                        final disp = (v['displayType'] ?? v['display_type'] ?? 'buttons').toString();
                                        final vals = (v['values'] as List?) ?? [];
                                        final catCount = (v['categoriesUsedCount'] ?? v['categories_used_count'] as num?)?.toInt() ?? 0;
                                        final cats = (v['categoriesUsed'] as List?) ?? [];
                                        final catNames = cats.isNotEmpty
                                            ? cats.map((e) => (e is Map ? e['name'] : e).toString()).join(', ')
                                            : 'Not linked to any category yet';
                                        final active = (v['isActive'] ?? v['is_active'] ?? true) == true;

                                        return DataRow(
                                          cells: [
                                            DataCell(Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (v['name'] ?? '').toString(),
                                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: badge.bg,
                                                        borderRadius: BorderRadius.circular(5),
                                                      ),
                                                      child: Text(
                                                        badge.label,
                                                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: badge.fg),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Display: $disp',
                                                      style: TextStyle(fontSize: 10.5, color: c.textMuted),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            )),
                                            DataCell(SizedBox(
                                              width: 340,
                                              child: Wrap(
                                                spacing: 5,
                                                runSpacing: 5,
                                                children: [
                                                  ...vals.take(8).map((raw) {
                                                    final lbl = (raw is Map ? raw['label'] : raw).toString();
                                                    return Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: c.surfaceSubtle,
                                                        borderRadius: BorderRadius.circular(7),
                                                        border: Border.all(color: c.border),
                                                      ),
                                                      child: Text(
                                                        lbl,
                                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary),
                                                      ),
                                                    );
                                                  }),
                                                  if (vals.length > 8)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: c.primarySoft,
                                                        borderRadius: BorderRadius.circular(7),
                                                      ),
                                                      child: Text(
                                                        '+${vals.length - 8} more',
                                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c.primary),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            )),
                                            DataCell(Container(
                                              width: 28,
                                              height: 28,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: c.surfaceSubtle,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: c.border),
                                              ),
                                              child: Text('${vals.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                            )),
                                            DataCell(Tooltip(
                                              message: catNames,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: catCount > 0 ? c.primarySoft : c.surfaceSubtle,
                                                  borderRadius: BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: catCount > 0 ? c.primary.withValues(alpha: 0.35) : c.border,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.account_tree_outlined, size: 13, color: catCount > 0 ? c.primary : c.textMuted),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      '$catCount Categories',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: catCount > 0 ? c.primary : c.textMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )),
                                            DataCell(StatusBadge(status: active ? 'Active' : 'Inactive')),
                                            DataCell(Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    visualDensity: VisualDensity.compact,
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                                  ),
                                                  onPressed: () => _openEditForm(v),
                                                  icon: Icon(Icons.edit_outlined, size: 14, color: c.primary),
                                                  label: Text('Edit', style: TextStyle(fontSize: 12, color: c.primary)),
                                                ),
                                                const SizedBox(width: 8),
                                                IconButton(
                                                  tooltip: 'Delete Variable',
                                                  onPressed: () => _deleteVariable(v),
                                                  icon: Icon(Icons.delete_outline, size: 18, color: c.danger),
                                                ),
                                              ],
                                            )),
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
