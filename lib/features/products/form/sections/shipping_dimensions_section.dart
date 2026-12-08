import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(text: widget.form.weight);
  }

  @override
  void didUpdateWidget(covariant ShippingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_weightCtrl.text != widget.form.weight) _weightCtrl.text = widget.form.weight;
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.form;
    return SizedBox(
      width: 260,
      child: TextField(
        controller: _weightCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Net Weight (gms)',
          hintText: 'e.g. 450',
        ),
        onChanged: (v) {
          form.weight = v;
          widget.onChanged();
        },
      ),
    );
  }
}
