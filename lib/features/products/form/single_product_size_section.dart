import 'package:flutter/material.dart';
import '../../../shared/widgets/horizontal_scroll_box.dart';
import 'product_form_state.dart';

Color parseHexColor(String? hex, {Color fallback = const Color(0xFF94A3B8)}) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  var clean = hex.trim().replaceFirst('#', '');
  if (clean.length == 3) {
    clean = clean.split('').map((c) => '$c$c').join();
  }
  if (clean.length == 6) clean = 'FF$clean';
  final val = int.tryParse(clean, radix: 16);
  return val != null ? Color(val) : fallback;
}

class SingleProductColourPicker extends StatefulWidget {
  final String value;
  final List<Map<String, dynamic>> masterColours;
  final ValueChanged<String> onChanged;

  const SingleProductColourPicker({
    super.key,
    required this.value,
    required this.masterColours,
    required this.onChanged,
  });

  @override
  State<SingleProductColourPicker> createState() => _SingleProductColourPickerState();
}

class _SingleProductColourPickerState extends State<SingleProductColourPicker> {
  bool _customMode = false;
  late final TextEditingController _customCtrl;

  @override
  void initState() {
    super.initState();
    _customCtrl = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant SingleProductColourPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _customCtrl.text != widget.value) {
      _customCtrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final seenKeys = <String>{};
    final uniqueColours = <({String value, String label, String? hex})>[];
    for (final c in widget.masterColours) {
      final rawVal = (c['value'] ?? c['label'] ?? c['name'] ?? '').toString().trim();
      final rawLbl = (c['label'] ?? c['value'] ?? c['name'] ?? rawVal).toString().trim();
      if (rawVal.isEmpty) continue;
      final lower = rawVal.toLowerCase();
      if (seenKeys.add(lower)) {
        uniqueColours.add((value: rawVal, label: rawLbl.isNotEmpty ? rawLbl : rawVal, hex: c['colorHex']?.toString()));
      }
    }

    final matched = widget.value.trim().isEmpty
        ? null
        : uniqueColours
            .where((u) => u.value == widget.value.trim() || u.value.toLowerCase() == widget.value.trim().toLowerCase())
            .firstOrNull;
    final isKnown = matched != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Text('Product Colour *', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
              onPressed: () => setState(() => _customMode = !_customMode),
              icon: Icon(_customMode ? Icons.list_alt : Icons.add, size: 14),
              label: Text(_customMode ? 'Pick from Master' : 'Custom Colour', style: const TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_customMode || (widget.value.isNotEmpty && !isKnown))
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customCtrl,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Royal Maroon, Dusty Rose, Navy Blue',
                  ),
                  onChanged: widget.onChanged,
                ),
              ),
              if (widget.value.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Clear colour',
                  onPressed: () {
                    _customCtrl.clear();
                    widget.onChanged('');
                  },
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ],
          )
        else
          DropdownButtonFormField<String>(
            key: ValueKey('colour-dd-${matched?.value ?? ''}-${uniqueColours.length}'),
            initialValue: matched?.value,
            isExpanded: true,
            decoration: const InputDecoration(hintText: 'Select product colour'),
            items: uniqueColours.map((c) {
              return DropdownMenuItem<String>(
                value: c.value,
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: parseHexColor(c.hex),
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.outlineVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c.label, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              );
            }).toList(),
            onChanged: (v) {
              if (v != null) widget.onChanged(v);
            },
          ),
        if (widget.value.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: parseHexColor(
                      widget.masterColours
                          .where((c) => (c['value'] ?? c['name']) == widget.value)
                          .firstOrNull?['colorHex']
                          ?.toString(),
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Selected: ${widget.value}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RowControllers {
  final TextEditingController sku;
  final TextEditingController mrp;
  final TextEditingController price;
  final TextEditingController cost;
  final TextEditingController stock;
  final TextEditingController lowStock;
  final Map<String, TextEditingController> measurements = {};

  _RowControllers(SingleProductSizeRow row, List<String> cols)
      : sku = TextEditingController(text: row.sku),
        mrp = TextEditingController(text: row.mrp),
        price = TextEditingController(text: row.price),
        cost = TextEditingController(text: row.costPrice),
        stock = TextEditingController(text: row.stock),
        lowStock = TextEditingController(text: row.lowStock) {
    for (final c in cols) {
      measurements[c] = TextEditingController(text: row.measurements[c] ?? '');
    }
  }

  void syncFromRow(SingleProductSizeRow row) {
    if (sku.text != row.sku) sku.text = row.sku;
    if (mrp.text != row.mrp) mrp.text = row.mrp;
    if (price.text != row.price) price.text = row.price;
    if (cost.text != row.costPrice) cost.text = row.costPrice;
    if (stock.text != row.stock) stock.text = row.stock;
    if (lowStock.text != row.lowStock) lowStock.text = row.lowStock;
  }

  void dispose() {
    sku.dispose();
    mrp.dispose();
    price.dispose();
    cost.dispose();
    stock.dispose();
    lowStock.dispose();
    for (final c in measurements.values) {
      c.dispose();
    }
  }
}

class SingleProductSizeSection extends StatefulWidget {
  final ProductFormState form;
  final List<String> availableSizes;
  final List<String> measurementColumns;
  final VoidCallback onChanged;

  const SingleProductSizeSection({
    super.key,
    required this.form,
    required this.availableSizes,
    required this.measurementColumns,
    required this.onChanged,
  });

  @override
  State<SingleProductSizeSection> createState() => _SingleProductSizeSectionState();
}

class _SingleProductSizeSectionState extends State<SingleProductSizeSection> {
  final _customSizeCtrl = TextEditingController();
  final _bulkMrpCtrl = TextEditingController();
  final _bulkPriceCtrl = TextEditingController();
  final _bulkCostCtrl = TextEditingController();
  final _bulkStockCtrl = TextEditingController(text: '25');
  final _bulkLowStockCtrl = TextEditingController(text: '5');

  // Single-SKU fallback controllers
  late final TextEditingController _singleMrpCtrl;
  late final TextEditingController _singlePriceCtrl;
  late final TextEditingController _singleCostCtrl;
  late final TextEditingController _singleSkuCtrl;
  late final TextEditingController _singleStockCtrl;
  late final TextEditingController _singleLowCtrl;

  // Persistent per-size controllers & lightweight summary notifier
  final Map<String, _RowControllers> _rowCtrls = {};
  final ValueNotifier<int> _summaryTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _singleMrpCtrl = TextEditingController(text: widget.form.mrp);
    _singlePriceCtrl = TextEditingController(text: widget.form.price);
    _singleCostCtrl = TextEditingController(text: widget.form.costPrice);
    _singleSkuCtrl = TextEditingController(text: widget.form.sku);
    _singleStockCtrl = TextEditingController(text: widget.form.stock);
    _singleLowCtrl = TextEditingController(text: widget.form.lowStockAlert);
    _ensureRowControllers();
  }

  @override
  void didUpdateWidget(covariant SingleProductSizeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.form != widget.form) {
      _clearRowCtrls();
      if (_singleMrpCtrl.text != widget.form.mrp) _singleMrpCtrl.text = widget.form.mrp;
      if (_singlePriceCtrl.text != widget.form.price) _singlePriceCtrl.text = widget.form.price;
      if (_singleCostCtrl.text != widget.form.costPrice) _singleCostCtrl.text = widget.form.costPrice;
      if (_singleSkuCtrl.text != widget.form.sku) _singleSkuCtrl.text = widget.form.sku;
      if (_singleStockCtrl.text != widget.form.stock) _singleStockCtrl.text = widget.form.stock;
      if (_singleLowCtrl.text != widget.form.lowStockAlert) _singleLowCtrl.text = widget.form.lowStockAlert;
      _ensureRowControllers();
    }
  }

  @override
  void dispose() {
    _customSizeCtrl.dispose();
    _bulkMrpCtrl.dispose();
    _bulkPriceCtrl.dispose();
    _bulkCostCtrl.dispose();
    _bulkStockCtrl.dispose();
    _bulkLowStockCtrl.dispose();
    _singleMrpCtrl.dispose();
    _singlePriceCtrl.dispose();
    _singleCostCtrl.dispose();
    _singleSkuCtrl.dispose();
    _singleStockCtrl.dispose();
    _singleLowCtrl.dispose();
    _summaryTick.dispose();
    _clearRowCtrls();
    super.dispose();
  }

  void _clearRowCtrls() {
    for (final rc in _rowCtrls.values) {
      rc.dispose();
    }
    _rowCtrls.clear();
  }

  void _ensureRowControllers() {
    for (final row in widget.form.singleProductSizes) {
      _rowCtrls.putIfAbsent(row.size, () => _RowControllers(row, widget.measurementColumns));
    }
  }

  _RowControllers _ctrlsFor(SingleProductSizeRow row) {
    return _rowCtrls.putIfAbsent(row.size, () => _RowControllers(row, widget.measurementColumns));
  }

  void _toggleSize(String sizeLabel) {
    final existingIdx = widget.form.singleProductSizes.indexWhere((s) => s.size == sizeLabel);
    setState(() {
      if (existingIdx >= 0) {
        widget.form.singleProductSizes.removeAt(existingIdx);
        _rowCtrls.remove(sizeLabel)?.dispose();
      } else {
        final baseSku = widget.form.sku.trim().isNotEmpty
            ? widget.form.sku.trim()
            : generateProductSku(widget.form.name, widget.form.brand);
        if (widget.form.sku.trim().isEmpty) widget.form.sku = baseSku;
        final newRow = SingleProductSizeRow(
          size: sizeLabel,
          sku: '$baseSku-${sizeLabel.replaceAll(' ', '')}',
          mrp: widget.form.mrp,
          price: widget.form.price,
          costPrice: widget.form.costPrice,
          stock: widget.form.stock.isNotEmpty ? widget.form.stock : '25',
          lowStock: widget.form.lowStockAlert.isNotEmpty ? widget.form.lowStockAlert : '5',
        );
        widget.form.singleProductSizes.add(newRow);
        _ctrlsFor(newRow);
      }
    });
    _summaryTick.value++;
    widget.onChanged();
  }

  void _selectAll() {
    setState(() {
      final baseSku = widget.form.sku.trim().isNotEmpty
          ? widget.form.sku.trim()
          : generateProductSku(widget.form.name, widget.form.brand);
      if (widget.form.sku.trim().isEmpty) widget.form.sku = baseSku;
      for (final s in widget.availableSizes) {
        if (!widget.form.singleProductSizes.any((r) => r.size == s)) {
          final newRow = SingleProductSizeRow(
            size: s,
            sku: '$baseSku-${s.replaceAll(' ', '')}',
            mrp: widget.form.mrp,
            price: widget.form.price,
            costPrice: widget.form.costPrice,
            stock: widget.form.stock.isNotEmpty ? widget.form.stock : '25',
            lowStock: widget.form.lowStockAlert.isNotEmpty ? widget.form.lowStockAlert : '5',
          );
          widget.form.singleProductSizes.add(newRow);
          _ctrlsFor(newRow);
        }
      }
    });
    _summaryTick.value++;
    widget.onChanged();
  }

  void _clearAll() {
    setState(() {
      widget.form.singleProductSizes.clear();
      _clearRowCtrls();
    });
    _summaryTick.value++;
    widget.onChanged();
  }

  void _addCustomSize() {
    final val = _customSizeCtrl.text.trim();
    if (val.isEmpty) return;
    if (!widget.form.singleProductSizes.any((r) => r.size.toLowerCase() == val.toLowerCase())) {
      _toggleSize(val);
    }
    _customSizeCtrl.clear();
  }

  void _applyBulkFill() {
    final mrp = _bulkMrpCtrl.text.trim();
    final price = _bulkPriceCtrl.text.trim();
    final cost = _bulkCostCtrl.text.trim();
    final stock = _bulkStockCtrl.text.trim();
    final low = _bulkLowStockCtrl.text.trim();

    for (final row in widget.form.singleProductSizes) {
      if (mrp.isNotEmpty) row.mrp = mrp;
      if (price.isNotEmpty) row.price = price;
      if (cost.isNotEmpty) row.costPrice = cost;
      if (stock.isNotEmpty) row.stock = stock;
      if (low.isNotEmpty) row.lowStock = low;
      _ctrlsFor(row).syncFromRow(row);
    }
    if (price.isNotEmpty) widget.form.price = price;
    if (mrp.isNotEmpty) widget.form.mrp = mrp;
    if (cost.isNotEmpty) widget.form.costPrice = cost;
    if (low.isNotEmpty) {
      widget.form.lowStockAlert = low;
      _singleLowCtrl.text = low;
    }
    _summaryTick.value++;
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = widget.form.singleProductSizes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Size Selection Header
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            const Text('Available Sizes (Click to Toggle)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: _selectAll, child: const Text('Select All')),
                TextButton(onPressed: rows.isEmpty ? null : _clearAll, child: const Text('Clear')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...widget.availableSizes.map((s) {
              final selected = rows.any((r) => r.size == s);
              return FilterChip(
                label: Text(s, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                selected: selected,
                onSelected: (_) => _toggleSize(s),
              );
            }),
            ...rows
                .where((r) => !widget.availableSizes.contains(r.size))
                .map((r) => FilterChip(
                      label: Text(r.size, style: const TextStyle(fontWeight: FontWeight.w700)),
                      selected: true,
                      onSelected: (_) => _toggleSize(r.size),
                    )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customSizeCtrl,
                decoration: const InputDecoration(
                  hintText: 'Add custom size (e.g. 42, Semi-Stitched, 11-12 Y)',
                  isDense: true,
                ),
                onSubmitted: (_) => _addCustomSize(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _addCustomSize,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Size'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (rows.isEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No sizes selected — using Single-SKU Pricing & Inventory (select size chips above for a full size matrix)',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    final fieldW = wide ? (constraints.maxWidth - 24) / 3 : (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singleMrpCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'MRP ₹'),
                            onChanged: (v) {
                              widget.form.mrp = v;
                              widget.onChanged();
                            },
                          ),
                        ),
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singlePriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Selling Price ₹ *',
                              errorText: () {
                                final raw = _singlePriceCtrl.text.trim();
                                if (raw.isEmpty) return null;
                                final sp = double.tryParse(raw);
                                final sm = double.tryParse(_singleMrpCtrl.text.trim()) ?? 0;
                                if (sp == null || sp <= 0) return 'Must be > ₹0';
                                if (sm > 0 && sp > sm) return 'Exceeds MRP ₹${sm.round()}';
                                return null;
                              }(),
                            ),
                            onChanged: (v) {
                              widget.form.price = v;
                              setState(() {});
                              widget.onChanged();
                            },
                          ),
                        ),
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singleCostCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Cost Price ₹'),
                            onChanged: (v) {
                              widget.form.costPrice = v;
                              widget.onChanged();
                            },
                          ),
                        ),
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singleSkuCtrl,
                            decoration: const InputDecoration(labelText: 'Product SKU'),
                            onChanged: (v) => widget.form.sku = v,
                          ),
                        ),
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singleStockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Stock Qty *',
                              errorText: (int.tryParse(_singleStockCtrl.text.trim()) ?? 0) < 0
                                  ? 'Cannot be < 0'
                                  : null,
                            ),
                            onChanged: (v) {
                              widget.form.stock = v;
                              setState(() {});
                              widget.onChanged();
                            },
                          ),
                        ),
                        SizedBox(
                          width: fieldW,
                          child: TextField(
                            controller: _singleLowCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Low Stock Alert'),
                            onChanged: (v) => widget.form.lowStockAlert = v,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ] else ...[
          // Bulk Fill Bar
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_fix_high, size: 15, color: cs.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Bulk Fill All ${rows.length} Sizes',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cs.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 105,
                      child: TextField(
                        controller: _bulkMrpCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'MRP ₹', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 115,
                      child: TextField(
                        controller: _bulkPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Selling ₹ *', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 105,
                      child: TextField(
                        controller: _bulkCostCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Cost ₹', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: _bulkStockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock', isDense: true),
                      ),
                    ),
                    SizedBox(
                      width: 95,
                      child: TextField(
                        controller: _bulkLowStockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Low Stock', isDense: true),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _applyBulkFill,
                      icon: const Icon(Icons.done_all, size: 16),
                      label: const Text('Apply to All Sizes'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Live Summary Strip (rebuilds ONLY this tiny strip via ValueNotifier)
          ValueListenableBuilder<int>(
            valueListenable: _summaryTick,
            builder: (context, _, __) {
              final totalStock = rows.fold<int>(0, (sum, r) => sum + (int.tryParse(r.stock.trim()) ?? 0));
              final prices = rows.map((r) => double.tryParse(r.price.trim()) ?? 0).where((p) => p > 0).toList();
              final minPrice = prices.isEmpty ? null : prices.reduce((a, b) => a < b ? a : b);
              final maxPrice = prices.isEmpty ? null : prices.reduce((a, b) => a > b ? a : b);
              return Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: Icon(Icons.inventory_2_outlined, size: 15, color: cs.primary),
                    label: Text('Total Stock: $totalStock units', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                  if (minPrice != null)
                    Chip(
                      avatar: Icon(Icons.currency_rupee, size: 15, color: cs.primary),
                      label: Text(
                        minPrice == maxPrice
                            ? 'Selling Price: ₹${minPrice.toStringAsFixed(0)}'
                            : 'Price Range: ₹${minPrice.toStringAsFixed(0)} – ₹${maxPrice!.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Lightweight Horizontal Fixed-Row Matrix (replaces slow Material DataTable)
          RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
              ),
              clipBehavior: Clip.antiAlias,
              child: HorizontalScrollBox(
                hintText: 'Left / Right scroll karein saare Size & Measurement columns dekhne ke liye',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row
                    Container(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          const SizedBox(width: 70, child: Text('Size', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 12),
                          const SizedBox(width: 125, child: Text('SKU', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 10),
                          const SizedBox(width: 82, child: Text('MRP ₹', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 10),
                          const SizedBox(width: 122, child: Text('Selling ₹ *', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 10),
                          const SizedBox(width: 78, child: Text('Cost ₹', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          const SizedBox(width: 10),
                          const SizedBox(width: 68, child: Text('Stock', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12))),
                          for (final col in widget.measurementColumns) ...[
                            const SizedBox(width: 10),
                            SizedBox(width: 84, child: Text(col, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5), overflow: TextOverflow.ellipsis)),
                          ],
                          const SizedBox(width: 44),
                        ],
                      ),
                    ),
                    // Size Rows with Persistent Controllers
                    for (int i = 0; i < rows.length; i++)
                      _buildSizeRow(context, rows[i], i),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _singleLowCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Product Low Stock Alert Threshold',
                    isDense: true,
                  ),
                  onChanged: (v) {
                    widget.form.lowStockAlert = v;
                    for (final r in widget.form.singleProductSizes) {
                      r.lowStock = v;
                    }
                    widget.onChanged();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Applies as single product-level alert threshold in inventory table.',
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSizeRow(BuildContext context, SingleProductSizeRow row, int index) {
    final cs = Theme.of(context).colorScheme;
    final ctrls = _ctrlsFor(row);

    return Container(
      key: ValueKey('row-${row.size}'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.35))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(row.size, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 125,
            child: TextField(
              controller: ctrls.sku,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
              onChanged: (v) {
                row.sku = v;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 82,
            child: TextField(
              controller: ctrls.mrp,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
              onChanged: (v) {
                row.mrp = v;
                _summaryTick.value++;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 122,
            child: ValueListenableBuilder<int>(
              valueListenable: _summaryTick,
              builder: (_, __, ___) {
                final sp = double.tryParse(row.price.trim()) ?? 0;
                final sm = double.tryParse(row.mrp.trim()) ?? 0;
                final hasErr = (row.price.trim().isNotEmpty && sp <= 0) || (sm > 0 && sp > sm);
                final disc = computeDiscountPercent(row.mrp, row.price);
                return Row(
                  children: [
                    SizedBox(
                      width: 82,
                      child: TextField(
                        controller: ctrls.price,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: hasErr ? cs.error : null,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          enabledBorder: hasErr
                              ? OutlineInputBorder(borderSide: BorderSide(color: cs.error, width: 1.4))
                              : null,
                          focusedBorder: hasErr
                              ? OutlineInputBorder(borderSide: BorderSide(color: cs.error, width: 1.8))
                              : null,
                        ),
                        onChanged: (v) {
                          row.price = v;
                          _summaryTick.value++;
                          widget.onChanged();
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: hasErr
                          ? Tooltip(
                              message: sp <= 0 ? 'Price must be > 0' : 'Exceeds MRP',
                              child: Icon(Icons.error_outline, size: 14, color: cs.error),
                            )
                          : (disc > 0
                              ? Text('-$disc%', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF10B981)))
                              : const SizedBox.shrink()),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 78,
            child: TextField(
              controller: ctrls.cost,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
              onChanged: (v) {
                row.costPrice = v;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 68,
            child: TextField(
              controller: ctrls.stock,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
              onChanged: (v) {
                row.stock = v;
                _summaryTick.value++;
                widget.onChanged();
              },
            ),
          ),
          for (final col in widget.measurementColumns) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 84,
              child: TextField(
                controller: ctrls.measurements[col],
                style: const TextStyle(fontSize: 12),
                decoration: InputDecoration(
                  hintText: col.split(' ').first,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                ),
                onChanged: (v) {
                  if (v.trim().isEmpty) {
                    row.measurements.remove(col);
                  } else {
                    row.measurements[col] = v.trim();
                  }
                  widget.onChanged();
                },
              ),
            ),
          ],
          SizedBox(
            width: 44,
            child: IconButton(
              tooltip: 'Remove ${row.size}',
              onPressed: () {
                setState(() {
                  widget.form.singleProductSizes.removeAt(index);
                  _rowCtrls.remove(row.size)?.dispose();
                });
                _summaryTick.value++;
                widget.onChanged();
              },
              icon: Icon(Icons.delete_outline, size: 18, color: cs.error),
            ),
          ),
        ],
      ),
    );
  }
}
