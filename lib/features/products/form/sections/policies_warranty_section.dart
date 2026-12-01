import 'package:flutter/material.dart';
import '../product_form_state.dart';

const List<String> kWarrantyPresets = [
  'No Warranty',
  '7 Days Seller Warranty',
  '1 Month Manufacturer Warranty',
  '6 Months Brand Warranty',
  '1 Year Brand Warranty',
];

const List<String> kReturnPolicyPresets = [
  '7 Days Return & Exchange',
  '10 Days Return & Exchange',
  '15 Days Exchange Only',
  'No Return / Final Sale',
];

const List<String> kServiceBadgePresets = [
  'Cash on Delivery',
  'Free Delivery',
  '100% Original Product',
  'Easy Exchange',
  'Quality Checked',
];

class PoliciesSection extends StatefulWidget {
  final ProductFormState form;
  final VoidCallback onChanged;

  const PoliciesSection({super.key, required this.form, required this.onChanged});

  @override
  State<PoliciesSection> createState() => _PoliciesSectionState();
}

class _PoliciesSectionState extends State<PoliciesSection> {
  late final TextEditingController _warrantyCtrl;
  late final TextEditingController _returnCtrl;

  @override
  void initState() {
    super.initState();
    _warrantyCtrl = TextEditingController(text: widget.form.warrantyPeriod);
    _returnCtrl = TextEditingController(text: widget.form.returnPolicy);
  }

  @override
  void didUpdateWidget(covariant PoliciesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_warrantyCtrl.text != widget.form.warrantyPeriod) {
      _warrantyCtrl.text = widget.form.warrantyPeriod;
    }
    if (_returnCtrl.text != widget.form.returnPolicy) {
      _returnCtrl.text = widget.form.returnPolicy;
    }
  }

  @override
  void dispose() {
    _warrantyCtrl.dispose();
    _returnCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Warranty Coverage', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kWarrantyPresets.map((p) {
            return ChoiceChip(
              label: Text(p, style: const TextStyle(fontSize: 12)),
              selected: widget.form.warrantyPeriod == p,
              onSelected: (_) {
                setState(() {
                  widget.form.warrantyPeriod = p;
                  _warrantyCtrl.text = p;
                });
                widget.onChanged();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _warrantyCtrl,
          decoration: const InputDecoration(labelText: 'Warranty Period (Custom or Selected)'),
          onChanged: (v) {
            widget.form.warrantyPeriod = v;
            widget.onChanged();
          },
        ),
        const SizedBox(height: 18),
        const Text('Return & Exchange Policy', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kReturnPolicyPresets.map((p) {
            return ChoiceChip(
              label: Text(p, style: const TextStyle(fontSize: 12)),
              selected: widget.form.returnPolicy == p,
              onSelected: (_) {
                setState(() {
                  widget.form.returnPolicy = p;
                  _returnCtrl.text = p;
                });
                widget.onChanged();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _returnCtrl,
          decoration: const InputDecoration(labelText: 'Return Policy (Custom or Selected)'),
          onChanged: (v) {
            widget.form.returnPolicy = v;
            widget.onChanged();
          },
        ),
        const SizedBox(height: 18),
        const Text('Trust & Service Badges', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kServiceBadgePresets.map((badge) {
            final active = widget.form.serviceBadges.contains(badge);
            return FilterChip(
              label: Text(badge, style: const TextStyle(fontSize: 12)),
              selected: active,
              onSelected: (sel) {
                setState(() {
                  if (sel) {
                    widget.form.serviceBadges.add(badge);
                  } else {
                    widget.form.serviceBadges.remove(badge);
                  }
                });
                widget.onChanged();
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
