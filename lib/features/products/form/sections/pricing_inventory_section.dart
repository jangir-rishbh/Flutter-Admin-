import 'package:flutter/material.dart';
import '../product_form_state.dart';
import '../single_product_size_section.dart';
import '../widgets/owner_profit_desk.dart';
import 'section_card_shell.dart';

class PricingInventorySection extends StatelessWidget {
  final ProductFormState active;
  final List<String> availableSizes;
  final List<String> measurementColumns;
  final VoidCallback onChanged;

  const PricingInventorySection({
    super.key,
    required this.active,
    required this.availableSizes,
    required this.measurementColumns,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cLabel = active.singleProductColour.trim().isNotEmpty
        ? active.singleProductColour.trim()
        : 'Active Variant';
    return SectionCardShell(
      stepNum: '2',
      title: 'Pricing, Sizes & Stock ($cLabel)',
      subtitle: 'Select sizes, bulk fill MRP/Selling price & manage stock & garment measurements',
      icon: Icons.straighten_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleProductSizeSection(
            form: active,
            availableSizes: availableSizes,
            measurementColumns: measurementColumns,
            onChanged: onChanged,
          ),
          const SizedBox(height: 16),
          OwnerProfitDesk(active: active),
        ],
      ),
    );
  }
}
