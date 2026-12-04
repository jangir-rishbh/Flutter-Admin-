import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../product_form_state.dart';

class ShippingSection extends StatefulWidget {
  final ProductFormState form;
  final VoidCallback onChanged;

  const ShippingSection({super.key, required this.form, required this.onChanged});

  @override
  State<ShippingSection> createState() => _ShippingSectionState();
}

class _ShippingSectionState extends State<ShippingSection> {
  late final TextEditingController _weightCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _widthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _deliveryNoteCtrl;

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(text: widget.form.weight);
    _lengthCtrl = TextEditingController(text: widget.form.length);
    _widthCtrl = TextEditingController(text: widget.form.width);
    _heightCtrl = TextEditingController(text: widget.form.height);
    _deliveryNoteCtrl = TextEditingController(text: widget.form.deliveryNote);
  }

  @override
  void didUpdateWidget(covariant ShippingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_weightCtrl.text != widget.form.weight) _weightCtrl.text = widget.form.weight;
    if (_lengthCtrl.text != widget.form.length) _lengthCtrl.text = widget.form.length;
    if (_widthCtrl.text != widget.form.width) _widthCtrl.text = widget.form.width;
    if (_heightCtrl.text != widget.form.height) _heightCtrl.text = widget.form.height;
    if (_deliveryNoteCtrl.text != widget.form.deliveryNote) _deliveryNoteCtrl.text = widget.form.deliveryNote;
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _deliveryNoteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 600;
            final w = wide ? (constraints.maxWidth - 36) / 4 : (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: w,
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Weight (kg)', hintText: 'e.g. 0.45'),
                    onChanged: (v) {
                      form.weight = v;
                      widget.onChanged();
                    },
                  ),
                ),
                SizedBox(
                  width: w,
                  child: TextField(
                    controller: _lengthCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Length (cm)', hintText: 'e.g. 30'),
                    onChanged: (v) {
                      form.length = v;
                      widget.onChanged();
                    },
                  ),
                ),
                SizedBox(
                  width: w,
                  child: TextField(
                    controller: _widthCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Width (cm)', hintText: 'e.g. 22'),
                    onChanged: (v) {
                      form.width = v;
                      widget.onChanged();
                    },
                  ),
                ),
                SizedBox(
                  width: w,
                  child: TextField(
                    controller: _heightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Height (cm)', hintText: 'e.g. 4'),
                    onChanged: (v) {
                      form.height = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 18,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String>(
                key: ValueKey('ship-cls-${form.shippingClass}'),
                isExpanded: true,
                initialValue: ['Standard', 'Express', 'Free Shipping', 'Heavy Parcel'].contains(form.shippingClass)
                    ? form.shippingClass
                    : 'Standard',
                decoration: const InputDecoration(labelText: 'Shipping Class'),
                items: const [
                  DropdownMenuItem(value: 'Standard', child: Text('Standard Shipping', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Express', child: Text('Express Dispatch', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Free Shipping', child: Text('Free Delivery', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Heavy Parcel', child: Text('Heavy / Oversized', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      form.shippingClass = v;
                      if (v == 'Free Shipping') {
                        form.isFreeDelivery = true;
                        if (!form.serviceBadges.contains('Free Delivery')) {
                          form.serviceBadges.insert(0, 'Free Delivery');
                        }
                      }
                    });
                    widget.onChanged();
                  }
                },
              ),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String>(
                key: ValueKey('pkg-type-${form.packageType}'),
                isExpanded: true,
                initialValue: ['Box', 'Polybag', 'Mailer', 'Carton'].contains(form.packageType)
                    ? form.packageType
                    : 'Box',
                decoration: const InputDecoration(labelText: 'Package Type'),
                items: const [
                  DropdownMenuItem(value: 'Box', child: Text('Box Packaging')),
                  DropdownMenuItem(value: 'Polybag', child: Text('Tamper-Proof Polybag')),
                  DropdownMenuItem(value: 'Mailer', child: Text('Courier Mailer')),
                  DropdownMenuItem(value: 'Carton', child: Text('Heavy Carton')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => form.packageType = v);
                    widget.onChanged();
                  }
                },
              ),
            ),
            FilterChip(
              label: const Text('Free Delivery Eligible'),
              selected: form.isFreeDelivery,
              onSelected: (v) {
                setState(() {
                  form.isFreeDelivery = v;
                  if (v) {
                    if (!form.serviceBadges.contains('Free Delivery')) {
                      form.serviceBadges.insert(0, 'Free Delivery');
                    }
                  } else {
                    form.serviceBadges.remove('Free Delivery');
                    if (form.shippingClass == 'Free Shipping') {
                      form.shippingClass = 'Standard';
                    }
                  }
                });
                widget.onChanged();
              },
            ),
            FilterChip(
              label: const Text('Fragile Item'),
              selected: form.fragile,
              onSelected: (v) {
                setState(() => form.fragile = v);
                widget.onChanged();
              },
            ),
            FilterChip(
              label: const Text('COD Eligible'),
              selected: form.codEligible,
              onSelected: (v) {
                setState(() => form.codEligible = v);
                widget.onChanged();
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<int>(
                key: ValueKey('disp-days-${form.dispatchDays}'),
                isExpanded: true,
                initialValue: [0, 1, 2, 3, 5].contains(form.dispatchDays) ? form.dispatchDays : 0,
                decoration: const InputDecoration(labelText: 'Dispatch Time (Added to Zone ETA)'),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Same / Next Day Dispatch (+0d)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 1, child: Text('1 Day Handling (+1d)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 2, child: Text('2 Days Handling (+2d)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 3, child: Text('3 Days Made-to-Order (+3d)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 5, child: Text('5 Days Custom Tailoring (+5d)', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => form.dispatchDays = v);
                    widget.onChanged();
                  }
                },
              ),
            ),
            SizedBox(
              width: 300,
              child: TextField(
                controller: _deliveryNoteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Public Delivery Promise Note (Optional)',
                  hintText: 'e.g. Dispatched within 24 hrs',
                ),
                onChanged: (v) {
                  form.deliveryNote = v;
                  widget.onChanged();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final c = context.colors;
            final cls = form.shippingClass.toLowerCase();
            final exprTrim = cls == 'express' ? -1 : (cls == 'heavy parcel' ? 1 : 0);
            final metroMin = (2 + exprTrim + form.dispatchDays).clamp(1, 30);
            final metroMax = (3 + exprTrim + form.dispatchDays).clamp(metroMin, 30);
            final stdMin = (3 + exprTrim + form.dispatchDays).clamp(1, 30);
            final stdMax = (5 + exprTrim + form.dispatchDays).clamp(stdMin, 30);
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.border),
              ),
              child: Text(
                'Calculated Delivery Preview: Metro Zones $metroMin–$metroMax days • Standard Zones $stdMin–$stdMax days • ${form.codEligible ? 'COD Eligible' : 'Prepaid Only'}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary),
              ),
            );
          },
        ),
      ],
    );
  }
}
