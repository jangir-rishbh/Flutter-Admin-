import 'package:flutter/material.dart';
import 'product_form_state.dart';

class CategoryWizardStep extends StatefulWidget {
  final List<Map<String, dynamic>> categories;
  final int? selectedCategoryId;
  final void Function(int categoryId, GarmentPresetType preset, String breadcrumbPath) onSelectCategory;
  final VoidCallback onCancel;

  const CategoryWizardStep({
    super.key,
    required this.categories,
    this.selectedCategoryId,
    required this.onSelectCategory,
    required this.onCancel,
  });

  @override
  State<CategoryWizardStep> createState() => _CategoryWizardStepState();
}

class _CategoryWizardStepState extends State<CategoryWizardStep> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  int? _l1Id;
  int? _l2Id;
  int? _l3Id;

  Map<int, Map<String, dynamic>> get _catMap {
    final map = <int, Map<String, dynamic>>{};
    for (final c in widget.categories) {
      final id = (c['id'] as num?)?.toInt();
      if (id != null) map[id] = c;
    }
    return map;
  }

  int _sortVal(Map<String, dynamic> c) => (c['sortOrder'] as num?)?.toInt() ?? 0;

  List<Map<String, dynamic>> get _level1 {
    final list = widget.categories
        .where((c) => c['parentId'] == null || (c['level'] as num?)?.toInt() == 1)
        .toList();
    list.sort((a, b) {
      final s = _sortVal(a).compareTo(_sortVal(b));
      return s != 0 ? s : (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString());
    });
    return list;
  }

  List<Map<String, dynamic>> get _level2 {
    if (_l1Id == null) return [];
    final list = widget.categories.where((c) => (c['parentId'] as num?)?.toInt() == _l1Id).toList();
    list.sort((a, b) {
      final s = _sortVal(a).compareTo(_sortVal(b));
      return s != 0 ? s : (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString());
    });
    return list;
  }

  List<Map<String, dynamic>> get _level3 {
    if (_l2Id == null) return [];
    final list = widget.categories.where((c) => (c['parentId'] as num?)?.toInt() == _l2Id).toList();
    list.sort((a, b) {
      final s = _sortVal(a).compareTo(_sortVal(b));
      return s != 0 ? s : (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString());
    });
    return list;
  }

  @override
  void initState() {
    super.initState();
    _syncFromSelectedId();
  }

  @override
  void didUpdateWidget(covariant CategoryWizardStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategoryId != widget.selectedCategoryId ||
        oldWidget.categories.length != widget.categories.length) {
      _syncFromSelectedId();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _syncFromSelectedId() {
    final map = _catMap;
    if (widget.selectedCategoryId != null && map.containsKey(widget.selectedCategoryId)) {
      final cur = map[widget.selectedCategoryId]!;
      final pid = (cur['parentId'] as num?)?.toInt();
      if (pid == null) {
        _l1Id = (cur['id'] as num).toInt();
        _l2Id = null;
        _l3Id = null;
      } else {
        final parent = map[pid];
        final gpid = (parent?['parentId'] as num?)?.toInt();
        if (parent != null && gpid == null) {
          _l1Id = pid;
          _l2Id = (cur['id'] as num).toInt();
          _l3Id = null;
        } else if (parent != null && gpid != null) {
          _l1Id = gpid;
          _l2Id = pid;
          _l3Id = (cur['id'] as num).toInt();
        }
      }
      return;
    }

    final l1 = _level1;
    if (l1.isNotEmpty && _l1Id == null) {
      _l1Id = (l1.first['id'] as num).toInt();
      final l2 = _level2;
      if (l2.isNotEmpty) {
        _l2Id = (l2.first['id'] as num).toInt();
      }
    }
  }

  List<_QuickCategoryChip> get _quickChips {
    final map = _catMap;
    final l3All = widget.categories.where((c) {
      if ((c['level'] as num?)?.toInt() == 3) return true;
      final pid = (c['parentId'] as num?)?.toInt();
      final p = pid != null ? map[pid] : null;
      return p != null && p['parentId'] != null;
    }).toList();

    const keywords = ['t-shirt', 'jeans', 'kurti', 'top', 'sneaker', 'shirt', 'suit', 'dress'];
    final chips = <_QuickCategoryChip>[];
    final seen = <int>{};

    void tryAdd(Map<String, dynamic> c) {
      final id = (c['id'] as num).toInt();
      if (seen.contains(id)) return;
      final pid = (c['parentId'] as num?)?.toInt();
      final p = pid != null ? map[pid] : null;
      final gid = (p?['parentId'] as num?)?.toInt();
      final g = gid != null ? map[gid] : null;
      if (p != null && g != null) {
        seen.add(id);
        chips.add(_QuickCategoryChip(
          l1Id: gid!,
          l2Id: pid!,
          l3Id: id,
          label: '${g['name']} > ${p['name']} > ${c['name']}',
        ));
      }
    }

    for (final kw in keywords) {
      final m = l3All.where((c) => (c['name'] ?? '').toString().toLowerCase().contains(kw)).firstOrNull;
      if (m != null) tryAdd(m);
      if (chips.length >= 5) break;
    }
    if (chips.length < 4) {
      for (final c in l3All) {
        tryAdd(c);
        if (chips.length >= 5) break;
      }
    }
    return chips;
  }

  List<_QuickCategoryChip> get _searchResults {
    final q = _searchQuery.trim().toLowerCase();
    if (q.length < 2) return [];
    final map = _catMap;
    final out = <_QuickCategoryChip>[];
    for (final c in widget.categories) {
      final name = (c['name'] ?? '').toString();
      if (!name.toLowerCase().contains(q)) continue;
      final id = (c['id'] as num).toInt();
      final pid = (c['parentId'] as num?)?.toInt();
      final p = pid != null ? map[pid] : null;
      final gid = (p?['parentId'] as num?)?.toInt();
      final g = gid != null ? map[gid] : null;
      if (p != null && g != null) {
        out.add(_QuickCategoryChip(
          l1Id: gid!,
          l2Id: pid!,
          l3Id: id,
          label: '${g['name']} > ${p['name']} > $name',
        ));
      } else if (p != null) {
        out.add(_QuickCategoryChip(
          l1Id: pid!,
          l2Id: id,
          l3Id: id,
          label: '${p['name']} > $name',
        ));
      }
      if (out.length >= 12) break;
    }
    return out;
  }

  String get _breadcrumb {
    final map = _catMap;
    final parts = <String>[];
    if (_l1Id != null && map[_l1Id] != null) parts.add(map[_l1Id]!['name'].toString());
    if (_l2Id != null && map[_l2Id] != null) parts.add(map[_l2Id]!['name'].toString());
    if (_l3Id != null && _l3Id != _l2Id && map[_l3Id] != null) parts.add(map[_l3Id]!['name'].toString());
    return parts.join(' > ');
  }

  int? get _effectiveSelectedId {
    if (_l3Id != null) return _l3Id;
    if (_l2Id != null && _level3.isEmpty) return _l2Id;
    if (_l1Id != null && _level2.isEmpty) return _l1Id;
    return null;
  }

  void _confirmSelection() {
    final targetId = _effectiveSelectedId;
    if (targetId == null) return;
    final map = _catMap;
    String nameOf(int? id) => id == null ? '' : (map[id]?['name']?.toString() ?? '');
    final l1Name = nameOf(_l1Id);
    final l2Name = nameOf(_l2Id);
    final l3Name = nameOf(_l3Id);
    final preset = detectGarmentPreset(l1Name, l2Name, l3Name);
    widget.onSelectCategory(targetId, preset, _breadcrumb);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final targetId = _effectiveSelectedId;
    final l1 = _level1;
    final l2 = _level2;
    final l3 = _level3;

    return Column(
      children: [
        // Top Wizard Progress Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 36,
                    width: 36,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.account_tree_outlined, color: cs.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Step 1 of 3 — Select Product Category',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Category selection unlocks tailored sizes, measurements & garment attributes',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
              _WizardStepperBar(activeStep: 1),
            ],
          ),
        ),

        // Quick Search & Chips Strip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.35))),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Search categories e.g. T-Shirts, Kurtis, Jeans, Sneakers...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
              if (_searchResults.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _searchResults.map((r) {
                    return ActionChip(
                      avatar: Icon(Icons.north_east_rounded, size: 14, color: cs.primary),
                      label: Text(r.label, style: const TextStyle(fontSize: 12)),
                      onPressed: () {
                        setState(() {
                          _l1Id = r.l1Id;
                          _l2Id = r.l2Id;
                          _l3Id = r.l3Id == r.l2Id ? null : r.l3Id;
                          _searchCtrl.clear();
                          _searchQuery = '';
                        });
                      },
                    );
                  }).toList(),
                ),
              ] else if (_quickChips.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Quick Select:',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                    ),
                    ..._quickChips.map((chip) {
                      final active = _l3Id == chip.l3Id;
                      return ChoiceChip(
                        label: Text(chip.label, style: const TextStyle(fontSize: 11.5)),
                        selected: active,
                        onSelected: (_) {
                          setState(() {
                            _l1Id = chip.l1Id;
                            _l2Id = chip.l2Id;
                            _l3Id = chip.l3Id;
                          });
                        },
                      );
                    }),
                  ],
                ),
              ],
            ],
          ),
        ),

        // 3-Column Cascading Picker
        Expanded(
          child: widget.categories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.folder_off_outlined, size: 40, color: cs.onSurfaceVariant),
                      const SizedBox(height: 10),
                      const Text('No categories loaded yet.', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 760;
                    final col1 = _CategoryColumn(
                      title: '1. DEPARTMENT',
                      icon: Icons.folder_outlined,
                      items: l1,
                      selectedId: _l1Id,
                      emptyHint: 'No departments found',
                      onTap: (c) {
                        final id = (c['id'] as num).toInt();
                        setState(() {
                          _l1Id = id;
                          final children = widget.categories
                              .where((x) => (x['parentId'] as num?)?.toInt() == id)
                              .toList();
                          _l2Id = children.isNotEmpty ? (children.first['id'] as num).toInt() : null;
                          _l3Id = null;
                        });
                      },
                    );

                    final col2 = _CategoryColumn(
                      title: '2. SUB-CATEGORY GROUP',
                      icon: Icons.layers_outlined,
                      items: l2,
                      selectedId: _l2Id,
                      emptyHint: _l1Id == null ? 'Select a department first' : 'No sub-categories',
                      onTap: (c) {
                        final id = (c['id'] as num).toInt();
                        setState(() {
                          _l2Id = id;
                          _l3Id = null;
                        });
                      },
                    );

                    final col3 = _CategoryColumn(
                      title: '3. PRODUCT LEAF CATEGORY',
                      icon: Icons.local_offer_outlined,
                      items: l3,
                      selectedId: _l3Id,
                      emptyHint: _l2Id == null
                          ? 'Select a group first'
                          : 'No leaf sub-categories (Group will be used)',
                      isLeafColumn: true,
                      onTap: (c) {
                        final id = (c['id'] as num).toInt();
                        setState(() => _l3Id = id);
                      },
                    );

                    if (isNarrow) {
                      return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          SizedBox(height: 200, child: col1),
                          const SizedBox(height: 12),
                          SizedBox(height: 200, child: col2),
                          const SizedBox(height: 12),
                          SizedBox(height: 220, child: col3),
                        ],
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Expanded(child: col1),
                          const SizedBox(width: 14),
                          Expanded(child: col2),
                          const SizedBox(width: 14),
                          Expanded(child: col3),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Bottom Confirmation Bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5))),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    targetId != null ? Icons.check_circle_rounded : Icons.info_outline,
                    size: 18,
                    color: targetId != null ? const Color(0xFF10B981) : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Text(
                      targetId != null
                          ? 'Selected: $_breadcrumb'
                          : 'Select a leaf category to continue',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: targetId != null ? cs.onSurface : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    onPressed: widget.onCancel,
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: targetId != null ? _confirmSelection : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                    label: const Text('Continue to Photos (Step 2)'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickCategoryChip {
  final int l1Id;
  final int l2Id;
  final int l3Id;
  final String label;
  const _QuickCategoryChip({
    required this.l1Id,
    required this.l2Id,
    required this.l3Id,
    required this.label,
  });
}

class _CategoryColumn extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> items;
  final int? selectedId;
  final String emptyHint;
  final bool isLeafColumn;
  final void Function(Map<String, dynamic>) onTap;

  const _CategoryColumn({
    required this.title,
    required this.icon,
    required this.items,
    required this.selectedId,
    required this.emptyHint,
    this.isLeafColumn = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.35))),
            ),
            child: Row(
              children: [
                Icon(icon, size: 15, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant, letterSpacing: 0.5),
                ),
                const Spacer(),
                Text(
                  '${items.length}',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cs.primary),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(emptyHint, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (_, i) {
                      final c = items[i];
                      final id = (c['id'] as num).toInt();
                      final active = id == selectedId;
                      return Material(
                        color: active ? cs.primaryContainer : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onTap(c),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (c['name'] ?? '').toString(),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                      color: active ? cs.onPrimaryContainer : cs.onSurface,
                                    ),
                                  ),
                                ),
                                Icon(
                                  active
                                      ? (isLeafColumn ? Icons.check_circle_rounded : Icons.chevron_right_rounded)
                                      : Icons.chevron_right_rounded,
                                  size: 16,
                                  color: active ? cs.primary : cs.onSurfaceVariant.withValues(alpha: 0.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _WizardStepperBar extends StatelessWidget {
  final int activeStep;
  const _WizardStepperBar({required this.activeStep});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget dot(int num, String label) {
      final done = num < activeStep;
      final cur = num == activeStep;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 22,
            width: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? const Color(0xFF10B981)
                  : (cur ? cs.primary : cs.surfaceContainerHighest),
            ),
            alignment: Alignment.center,
            child: done
                ? const Icon(Icons.check, size: 13, color: Colors.white)
                : Text(
                    '$num',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: cur ? Colors.white : cs.onSurfaceVariant,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: cur ? FontWeight.w700 : FontWeight.w500,
              color: cur ? cs.onSurface : cs.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        dot(1, 'Category'),
        Icon(Icons.chevron_right, size: 15, color: cs.onSurfaceVariant),
        dot(2, 'Photos'),
        Icon(Icons.chevron_right, size: 15, color: cs.onSurfaceVariant),
        dot(3, 'Details'),
      ],
    );
  }
}
