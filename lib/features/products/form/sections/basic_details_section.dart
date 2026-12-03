import 'package:flutter/material.dart';
import '../product_form_state.dart';
import '../single_product_size_section.dart';
import 'section_card_shell.dart';

class BasicDetailsSection extends StatefulWidget {
  final ProductFormState root;
  final ProductFormState active;
  final String categoryBreadcrumb;
  final List<String> brandNames;
  final List<Map<String, dynamic>> masterColours;
  final bool slugManuallyEdited;
  final ValueChanged<bool> onSlugManualChanged;
  final VoidCallback onChangeCategory;
  final VoidCallback onAddBrand;
  final VoidCallback onColourOrBrandChanged;
  final VoidCallback onFieldChanged;

  const BasicDetailsSection({
    super.key,
    required this.root,
    required this.active,
    required this.categoryBreadcrumb,
    required this.brandNames,
    required this.masterColours,
    required this.slugManuallyEdited,
    required this.onSlugManualChanged,
    required this.onChangeCategory,
    required this.onAddBrand,
    required this.onColourOrBrandChanged,
    required this.onFieldChanged,
  });

  @override
  State<BasicDetailsSection> createState() => _BasicDetailsSectionState();
}

class _BasicDetailsSectionState extends State<BasicDetailsSection> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _slugCtrl;
  late final TextEditingController _countryCtrl;
  bool _titleTouched = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.root.name);
    _slugCtrl = TextEditingController(text: widget.root.slug);
    _countryCtrl = TextEditingController(text: widget.root.countryOfOrigin);
  }

  @override
  void didUpdateWidget(covariant BasicDetailsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_nameCtrl.text != widget.root.name) {
      _nameCtrl.text = widget.root.name;
    }
    if (_slugCtrl.text != widget.root.slug) {
      _slugCtrl.text = widget.root.slug;
    }
    if (_countryCtrl.text != widget.root.countryOfOrigin) {
      _countryCtrl.text = widget.root.countryOfOrigin;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _slugCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final wide = screenW >= 720;

    return SectionCardShell(
      stepNum: '1',
      title: 'Basic Product Details',
      subtitle: 'Product identity, URL slug, brand, colour & visibility status',
      icon: Icons.badge_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: 'Product Title *',
              hintText: 'e.g. Men Oversized Heavyweight Graphic Cotton T-Shirt',
              errorText: _titleTouched && _nameCtrl.text.trim().isEmpty
                  ? 'Product Title is required'
                  : null,
            ),
            onChanged: (v) {
              if (!_titleTouched) setState(() => _titleTouched = true);
              widget.root.name = v;
              if (!widget.slugManuallyEdited) {
                final s = productSlugify(v);
                widget.root.slug = s;
                _slugCtrl.text = s;
              }
              setState(() {});
              widget.onFieldChanged();
            },
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = wide && constraints.maxWidth >= 560;
              final w = twoCol ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  SizedBox(
                    width: w,
                    child: TextField(
                      controller: _slugCtrl,
                      decoration: InputDecoration(
                        labelText: 'URL Slug',
                        suffixIcon: IconButton(
                          tooltip: 'Regenerate slug from title',
                          icon: const Icon(Icons.refresh, size: 18),
                          onPressed: () {
                            final s = productSlugify(widget.root.name);
                            widget.root.slug = s;
                            _slugCtrl.text = s;
                            widget.onSlugManualChanged(false);
                            widget.onFieldChanged();
                          },
                        ),
                      ),
                      onChanged: (v) {
                        widget.onSlugManualChanged(true);
                        widget.root.slug = v;
                        widget.onFieldChanged();
                      },
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Selected Category *'),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.categoryBreadcrumb.isNotEmpty
                                  ? widget.categoryBreadcrumb
                                  : 'No category selected',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            onPressed: widget.onChangeCategory,
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('brand-${widget.root.brand}-${widget.brandNames.length}'),
                            initialValue: widget.root.brand.trim().isNotEmpty
                                ? widget.root.brand.trim()
                                : widget.brandNames.first,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Brand'),
                            items: widget.brandNames
                                .map((b) => DropdownMenuItem(value: b, child: Text(b, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => widget.root.brand = v);
                                widget.onColourOrBrandChanged();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: IconButton.outlined(
                            tooltip: 'Add New Brand',
                            onPressed: widget.onAddBrand,
                            icon: const Icon(Icons.add),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TextField(
                      controller: _countryCtrl,
                      decoration: const InputDecoration(labelText: 'Country of Origin'),
                      onChanged: (v) {
                        widget.root.countryOfOrigin = v;
                        widget.onFieldChanged();
                      },
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: SingleProductColourPicker(
                      value: widget.active.singleProductColour,
                      masterColours: widget.masterColours,
                      onChanged: (c) {
                        setState(() {
                          widget.active.singleProductColour = c;
                          widget.active.colorFamily = c;
                        });
                        widget.onColourOrBrandChanged();
                      },
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Visibility Status', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'draft', label: Text('Draft'), icon: Icon(Icons.edit_note, size: 16)),
                            ButtonSegment(value: 'active', label: Text('Active'), icon: Icon(Icons.check_circle_outline, size: 16)),
                            ButtonSegment(value: 'archived', label: Text('Archived'), icon: Icon(Icons.archive_outlined, size: 16)),
                          ],
                          selected: {widget.root.status},
                          onSelectionChanged: (sel) {
                            setState(() => widget.root.status = sel.first);
                            widget.onFieldChanged();
                          },
                        ),
                        const SizedBox(height: 10),
                        FilterChip(
                          avatar: Icon(
                            Icons.new_releases_outlined,
                            size: 15,
                            color: widget.root.isNew ? Theme.of(context).colorScheme.primary : null,
                          ),
                          label: const Text('Show "NEW" Arrival Badge on Storefront', style: TextStyle(fontSize: 12)),
                          selected: widget.root.isNew,
                          onSelected: (v) {
                            setState(() => widget.root.isNew = v);
                            widget.onFieldChanged();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
