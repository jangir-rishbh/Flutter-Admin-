import 'package:flutter/material.dart';
import '../product_form_state.dart';
import '../widgets/rich_text_toolbar.dart';

const Map<String, List<String>> kCategoryAttrFallbackOptions = {
  'fabric': [
    'Cotton',
    'Pure Cotton',
    'Linen',
    'Silk',
    'Polyester',
    'Rayon',
    'Denim',
    'Wool',
    'Georgette',
    'Chiffon',
    'Crepe',
    'Cotton Blend',
    'Chanderi',
    'Banarasi Silk',
  ],
  'fit': [
    'Regular Fit',
    'Slim Fit',
    'Relaxed Fit',
    'Oversized',
    'A-Line',
    'Straight',
    'Flared',
    'Tailored Fit',
    'Loose Fit',
  ],
  'pattern': [
    'Solid',
    'Printed',
    'Striped',
    'Checked',
    'Floral',
    'Embroidered',
    'Self Design',
    'Geometric',
    'Abstract',
    'Bandhani',
    'Block Print',
  ],
  'neck': [
    'Round Neck',
    'V-Neck',
    'Collar',
    'Mandarin Collar',
    'Polo Collar',
    'Boat Neck',
    'Square Neck',
    'Crew Neck',
    'Hooded',
    'Sweetheart Neck',
  ],
  'sleeve': [
    'Half Sleeve',
    'Full Sleeve',
    'Sleeveless',
    '3/4 Sleeve',
    'Short Sleeve',
    'Drop Shoulder',
    'Roll-Up Sleeve',
    'Cap Sleeve',
  ],
  'occasion': [
    'Casual',
    'Formal',
    'Festive',
    'Party',
    'Wedding',
    'Ethnic',
    'Sports / Active',
    'Daily Wear',
    'Office Wear',
  ],
  'season': ['All Season', 'Summer', 'Winter', 'Monsoon', 'Festive'],
  'soleMaterial': ['EVA', 'Rubber', 'TPR', 'PU', 'Leather', 'Memory Foam', 'Phylon'],
  'material': ['Genuine Leather', 'Faux Leather', 'Canvas', 'Cotton', 'Metal', 'Synthetic', 'Polyester'],
  'cardSlots': ['2 Slots', '4 Slots', '6 Slots', '8+ Slots'],
  'compartments': ['1 Compartment', '2 Compartments', '3 Compartments', '4+ Compartments'],
  'closureType': ['Zipper', 'Magnetic Snap', 'Button', 'Drawstring', 'Slip-On', 'Lace-Up', 'Bi-Fold'],
  'coinPocket': ['Yes (Zippered)', 'Yes (Button)', 'No'],
};

const List<String> kWashCarePresets = [
  'Machine Wash Cold',
  'Hand Wash Gently',
  'Do Not Bleach',
  'Dry in Shade',
  'Dry Clean Only',
];

class DescriptionAndSpecsSection extends StatefulWidget {
  final ProductFormState form;
  final GarmentPresetType preset;
  final List<Map<String, dynamic>> masterAttributes;
  final VoidCallback onChanged;

  const DescriptionAndSpecsSection({
    super.key,
    required this.form,
    required this.preset,
    required this.masterAttributes,
    required this.onChanged,
  });

  @override
  State<DescriptionAndSpecsSection> createState() => _DescriptionAndSpecsSectionState();
}

class _DescriptionAndSpecsSectionState extends State<DescriptionAndSpecsSection> {
  late final TextEditingController _shortCtrl;
  late final TextEditingController _fullCtrl;
  final _highlightCtrl = TextEditingController();
  final _washCtrl = TextEditingController();
  final _packageCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _specKeyCtrl = TextEditingController();
  final _specValCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _shortCtrl = TextEditingController(text: widget.form.shortDescription);
    _fullCtrl = TextEditingController(text: widget.form.fullDescription);
  }

  @override
  void didUpdateWidget(covariant DescriptionAndSpecsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shortCtrl.text != widget.form.shortDescription) {
      _shortCtrl.text = widget.form.shortDescription;
    }
    if (_fullCtrl.text != widget.form.fullDescription) {
      _fullCtrl.text = widget.form.fullDescription;
    }
  }

  @override
  void dispose() {
    _shortCtrl.dispose();
    _fullCtrl.dispose();
    _highlightCtrl.dispose();
    _washCtrl.dispose();
    _packageCtrl.dispose();
    _tagCtrl.dispose();
    _specKeyCtrl.dispose();
    _specValCtrl.dispose();
    super.dispose();
  }

  void _notify() {
    setState(() {});
    widget.onChanged();
  }

  List<({String key, String label, List<String> options, String value, ValueChanged<String> setter})> _attributeFields() {
    List<String> optsFor(String key) {
      final found = widget.masterAttributes.where((a) {
        final slug = (a['slug'] ?? '').toString().toLowerCase();
        final name = (a['name'] ?? '').toString().toLowerCase();
        return slug.contains(key.toLowerCase()) || name.contains(key.toLowerCase());
      }).firstOrNull;
      final dynamicVals = ((found?['values'] as List?) ?? [])
          .map((e) => e is Map ? (e['value'] ?? e['name'] ?? '').toString() : e.toString())
          .where((s) => s.isNotEmpty)
          .toList();
      final fb = kCategoryAttrFallbackOptions[key] ?? [];
      return {...dynamicVals, ...fb}.toList();
    }

    final f = widget.form;
    if (widget.preset == GarmentPresetType.footwear) {
      return [
        (key: 'material', label: 'Upper Material', options: optsFor('material'), value: f.material, setter: (v) => f.material = v),
        (key: 'soleMaterial', label: 'Sole Material', options: optsFor('soleMaterial'), value: f.soleMaterial, setter: (v) => f.soleMaterial = v),
        (key: 'closureType', label: 'Closure Type', options: optsFor('closureType'), value: f.closureType, setter: (v) => f.closureType = v),
        (key: 'occasion', label: 'Occasion', options: optsFor('occasion'), value: f.occasion, setter: (v) => f.occasion = v),
        (key: 'season', label: 'Season', options: optsFor('season'), value: f.season, setter: (v) => f.season = v),
      ];
    }

    return [
      (key: 'fabric', label: 'Fabric / Material', options: optsFor('fabric'), value: f.fabric, setter: (v) => f.fabric = v),
      (key: 'fit', label: 'Fit / Cut', options: optsFor('fit'), value: f.fit, setter: (v) => f.fit = v),
      (key: 'pattern', label: 'Pattern / Print', options: optsFor('pattern'), value: f.pattern, setter: (v) => f.pattern = v),
      (key: 'neck', label: 'Neck / Collar', options: optsFor('neck'), value: f.neck, setter: (v) => f.neck = v),
      (key: 'sleeve', label: 'Sleeve Type', options: optsFor('sleeve'), value: f.sleeve, setter: (v) => f.sleeve = v),
      (key: 'occasion', label: 'Occasion', options: optsFor('occasion'), value: f.occasion, setter: (v) => f.occasion = v),
      (key: 'season', label: 'Season', options: optsFor('season'), value: f.season, setter: (v) => f.season = v),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final attrs = _attributeFields();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SubStepHeader(numLabel: '01', title: 'Short Description'),
        const SizedBox(height: 8),
        TextField(
          controller: _shortCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Crisp 1-2 line summary shown on product cards and top of PDP...',
          ),
          onChanged: (v) {
            widget.form.shortDescription = v;
            widget.onChanged();
          },
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '02', title: 'Key Highlights'),
        const SizedBox(height: 8),
        _EditableStringList(
          items: widget.form.highlights,
          controller: _highlightCtrl,
          hintText: 'e.g. 100% Breathable Combed Cotton, Fade-Resistant Dye',
          addButtonLabel: 'Add Highlight',
          onChanged: _notify,
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '03', title: 'Full Product Story & Description (Rich HTML)'),
        const SizedBox(height: 8),
        RichTextEditorBox(
          controller: _fullCtrl,
          hintText: 'Detailed description covering craftsmanship, styling tips, feel, and comfort...',
          onChanged: (v) {
            widget.form.fullDescription = v;
            widget.onChanged();
          },
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '04', title: 'Garment & Category Attributes'),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 680 ? 3 : (constraints.maxWidth >= 420 ? 2 : 1);
            final w = (constraints.maxWidth - (12 * (cols - 1))) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: attrs.map((a) {
                final opts = a.value.isNotEmpty && !a.options.contains(a.value)
                    ? [a.value, ...a.options]
                    : a.options;
                return SizedBox(
                  width: w,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('attr-${a.key}-${a.value}'),
                    initialValue: a.value.isNotEmpty ? a.value : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: a.label),
                    items: [
                      const DropdownMenuItem<String>(value: '', child: Text('Not specified', overflow: TextOverflow.ellipsis)),
                      ...opts.map((o) => DropdownMenuItem<String>(value: o, child: Text(o, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: (v) {
                      a.setter(v ?? '');
                      _notify();
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 14),

        Text('Additional Key-Value Specifications', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
        const SizedBox(height: 8),
        if (widget.form.specifications.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(widget.form.specifications.length, (i) {
              final sp = widget.form.specifications[i];
              return InputChip(
                label: Text('${sp.key}: ${sp.value}', style: const TextStyle(fontSize: 12)),
                onDeleted: () {
                  widget.form.specifications.removeAt(i);
                  _notify();
                },
              );
            }),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 190,
              child: TextField(
                controller: _specKeyCtrl,
                decoration: const InputDecoration(hintText: 'Spec Name (e.g. GSM)', isDense: true),
              ),
            ),
            SizedBox(
              width: 210,
              child: TextField(
                controller: _specValCtrl,
                decoration: const InputDecoration(hintText: 'Value (e.g. 220 GSM)', isDense: true),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                final k = _specKeyCtrl.text.trim();
                final v = _specValCtrl.text.trim();
                if (k.isEmpty || v.isEmpty) return;
                widget.form.specifications.add(SpecPair(key: k, value: v));
                _specKeyCtrl.clear();
                _specValCtrl.clear();
                _notify();
              },
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Add Spec'),
            ),
          ],
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '05', title: 'Wash & Care Instructions'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kWashCarePresets.map((preset) {
            final active = widget.form.washCare.contains(preset);
            return FilterChip(
              label: Text(preset, style: const TextStyle(fontSize: 12)),
              selected: active,
              onSelected: (sel) {
                if (sel) {
                  widget.form.washCare.add(preset);
                } else {
                  widget.form.washCare.remove(preset);
                }
                _notify();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        _EditableStringList(
          items: widget.form.washCare,
          controller: _washCtrl,
          hintText: 'Add custom wash care rule (e.g. Steam Iron Low)...',
          addButtonLabel: 'Add Care Rule',
          onChanged: _notify,
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '06', title: 'In the Box / Package Contents'),
        const SizedBox(height: 8),
        _EditableStringList(
          items: widget.form.packageContents,
          controller: _packageCtrl,
          hintText: 'e.g. 1N Kurta, 1N Pyjama, 1N Brand Carry Bag',
          addButtonLabel: 'Add Item',
          onChanged: _notify,
        ),
        const SizedBox(height: 18),

        const _SubStepHeader(numLabel: '07', title: 'Product Search Tags'),
        const SizedBox(height: 8),
        _EditableStringList(
          items: widget.form.tags,
          controller: _tagCtrl,
          hintText: 'e.g. festive, pure cotton, summer wear, ethnic...',
          addButtonLabel: 'Add Tag',
          onChanged: _notify,
        ),
      ],
    );
  }
}

class _SubStepHeader extends StatelessWidget {
  final String numLabel;
  final String title;
  const _SubStepHeader({required this.numLabel, required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(numLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: cs.primary)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _EditableStringList extends StatelessWidget {
  final List<String> items;
  final TextEditingController controller;
  final String hintText;
  final String addButtonLabel;
  final VoidCallback onChanged;

  const _EditableStringList({
    required this.items,
    required this.controller,
    required this.hintText,
    required this.addButtonLabel,
    required this.onChanged,
  });

  void _add() {
    final v = controller.text.trim();
    if (v.isEmpty) return;
    if (!items.contains(v)) {
      items.add(v);
      onChanged();
    }
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (items.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(items.length, (i) {
              return InputChip(
                label: Text(items[i], style: const TextStyle(fontSize: 12)),
                deleteIconColor: cs.error,
                onDeleted: () {
                  items.removeAt(i);
                  onChanged();
                },
              );
            }),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(hintText: hintText, isDense: true),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add, size: 15),
              label: Text(addButtonLabel),
            ),
          ],
        ),
      ],
    );
  }
}
