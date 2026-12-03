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
  late final TextEditingController _customBadgeCtrl;

  @override
  void initState() {
    super.initState();
    _warrantyCtrl = TextEditingController(text: widget.form.warrantyPeriod);
    _returnCtrl = TextEditingController(text: widget.form.returnPolicy);
    _customBadgeCtrl = TextEditingController();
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
    _customBadgeCtrl.dispose();
    super.dispose();
  }

  IconData _iconForBadge(String badge) {
    final lower = badge.toLowerCase();
    if (lower.contains('express') || lower.contains('fast')) return Icons.bolt_outlined;
    if (lower.contains('free') || lower.contains('delivery') || lower.contains('shipping')) {
      return Icons.local_shipping_outlined;
    }
    if (lower.contains('cash') || lower.contains('cod') || lower.contains('payment')) return Icons.payments_outlined;
    if (lower.contains('return') || lower.contains('exchange')) return Icons.autorenew;
    if (lower.contains('warranty')) return Icons.workspace_premium_outlined;
    if (lower.contains('quality') || lower.contains('checked')) return Icons.verified_outlined;
    return Icons.verified_user_outlined;
  }

  void _addCustomBadge() {
    final val = _customBadgeCtrl.text.trim();
    if (val.isEmpty) return;
    if (!widget.form.serviceBadges.contains(val)) {
      setState(() {
        widget.form.serviceBadges.add(val);
        _customBadgeCtrl.clear();
      });
      widget.onChanged();
    } else {
      _customBadgeCtrl.clear();
    }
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
                  if (p.toLowerCase().contains('no return')) {
                    widget.form.serviceBadges.remove('Easy Exchange');
                  }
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
        const Text('Trust & Service Badges (Storefront Bar)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...kServiceBadgePresets.map((badge) {
              final active = widget.form.serviceBadges.contains(badge);
              return FilterChip(
                label: Text(badge, style: const TextStyle(fontSize: 12)),
                selected: active,
                onSelected: (sel) {
                  setState(() {
                    if (sel) {
                      if (badge == 'Easy Exchange' &&
                          widget.form.returnPolicy.toLowerCase().contains('no return')) {
                        widget.form.returnPolicy = '7 Days Return & Exchange';
                        _returnCtrl.text = widget.form.returnPolicy;
                      }
                      if (badge == 'Free Delivery') {
                        widget.form.isFreeDelivery = true;
                      }
                      widget.form.serviceBadges.add(badge);
                    } else {
                      if (badge == 'Free Delivery') {
                        widget.form.isFreeDelivery = false;
                        if (widget.form.shippingClass == 'Free Shipping') {
                          widget.form.shippingClass = 'Standard';
                        }
                      }
                      widget.form.serviceBadges.remove(badge);
                    }
                  });
                  widget.onChanged();
                },
              );
            }),
            ...widget.form.serviceBadges
                .where((b) => !kServiceBadgePresets.contains(b))
                .map((custom) => InputChip(
                      label: Text(custom, style: const TextStyle(fontSize: 12)),
                      onDeleted: () {
                        setState(() => widget.form.serviceBadges.remove(custom));
                        widget.onChanged();
                      },
                    )),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customBadgeCtrl,
                decoration: const InputDecoration(
                  hintText: 'Add custom badge (e.g. Express 24h Dispatch, Handcrafted Jaipur)...',
                  isDense: true,
                ),
                onSubmitted: (_) => _addCustomBadge(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _addCustomBadge,
              icon: const Icon(Icons.add, size: 15),
              label: const Text('Add Badge'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STOREFRONT TRUST BAR PREVIEW',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              if (widget.form.serviceBadges.isEmpty)
                const Text('Using Storefront fallback: Fast Delivery • Return Policy • 100% Original Products',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey))
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: widget.form.serviceBadges.map((b) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_iconForBadge(b), size: 15, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text(b, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
