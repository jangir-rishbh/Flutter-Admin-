import 'package:flutter/material.dart';
import '../product_form_state.dart';

/// Next.js parity Owner Profit & Investment Desk showing GST-inclusive margin,
/// per-unit net profit, discount %, capital deployed across variants, and projected profit.
class OwnerProfitDesk extends StatefulWidget {
  final ProductFormState active;

  const OwnerProfitDesk({super.key, required this.active});

  @override
  State<OwnerProfitDesk> createState() => _OwnerProfitDeskState();
}

class _OwnerProfitDeskState extends State<OwnerProfitDesk> {
  double _gstRate = 5.0; // Default 5% textile/apparel GST slab in India

  String _formatInr(double value) {
    final abs = value.abs().round();
    final str = abs.toString();
    final sign = value < 0 ? '-' : '';
    if (str.length <= 3) return '$sign₹$str';
    final last3 = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final buf = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) buf.write(',');
      buf.write(rest[i]);
    }
    return '$sign₹$buf,$last3';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = widget.active.singleProductSizes;

    double repPrice = double.tryParse(widget.active.price.trim()) ?? 0;
    double repMrp = double.tryParse(widget.active.mrp.trim()) ?? 0;
    double repCost = double.tryParse(widget.active.costPrice.trim()) ?? 0;

    int totalStock = 0;
    double totalInvestment = 0;
    double totalRevenue = 0;

    if (rows.isNotEmpty) {
      for (final r in rows) {
        final p = double.tryParse(r.price.trim()) ?? repPrice;
        final m = double.tryParse(r.mrp.trim()) ?? repMrp;
        final c = double.tryParse(r.costPrice.trim()) ?? repCost;
        final s = int.tryParse(r.stock.trim()) ?? 0;
        if (repPrice <= 0 && p > 0) repPrice = p;
        if (repMrp <= 0 && m > 0) repMrp = m;
        if (repCost <= 0 && c > 0) repCost = c;
        totalStock += s;
        totalInvestment += c * s;
        totalRevenue += p * s;
      }
    } else {
      totalStock = int.tryParse(widget.active.stock.trim()) ?? 0;
      totalInvestment = repCost * totalStock;
      totalRevenue = repPrice * totalStock;
    }

    final gstPerUnit = repPrice > 0 ? (repPrice * _gstRate) / (100 + _gstRate) : 0.0;
    final netProfitPerUnit = repPrice - repCost - gstPerUnit;
    final marginPercent = repPrice > 0 ? (netProfitPerUnit / repPrice) * 100 : 0.0;
    final discountPercent = (repMrp > repPrice && repMrp > 0)
        ? (((repMrp - repPrice) / repMrp) * 100).round()
        : 0;
    final totalGst = totalRevenue > 0 ? (totalRevenue * _gstRate) / (100 + _gstRate) : 0.0;
    final totalPotentialProfit = totalRevenue - totalInvestment - totalGst;

    Color healthBg;
    Color healthFg;
    String healthLabel;
    if (repPrice <= 0 || repCost <= 0) {
      healthBg = cs.surfaceContainerHighest;
      healthFg = cs.onSurfaceVariant;
      healthLabel = 'Enter Price & Cost';
    } else if (marginPercent >= 35) {
      healthBg = const Color(0xFFDCFCE7);
      healthFg = const Color(0xFF15803D);
      healthLabel = 'High Margin';
    } else if (marginPercent >= 15) {
      healthBg = const Color(0xFFFEF3C7);
      healthFg = const Color(0xFFB45309);
      healthLabel = 'Moderate Margin';
    } else {
      healthBg = const Color(0xFFFEE2E2);
      healthFg = const Color(0xFFB91C1C);
      healthLabel = 'Low / Risk Margin';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.calculate_outlined, size: 17, color: cs.primary),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Owner Profit & Investment Desk', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                        Text(
                          'Private internal unit economics & inventory capital breakdown',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('GST Slab:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
                  const SizedBox(width: 6),
                  DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: DropdownButton<double>(
                        value: _gstRate,
                        isDense: true,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurface),
                        items: const [
                          DropdownMenuItem(value: 0.0, child: Text('0%')),
                          DropdownMenuItem(value: 5.0, child: Text('5%')),
                          DropdownMenuItem(value: 12.0, child: Text('12%')),
                          DropdownMenuItem(value: 18.0, child: Text('18%')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _gstRate = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: healthBg, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      healthLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: healthFg),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 640 ? 4 : 2;
              final w = (constraints.maxWidth - (10 * (cols - 1))) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetricTile(
                    width: w,
                    label: 'Net Profit / Unit',
                    value: _formatInr(netProfitPerUnit),
                    sub: 'After ${_gstRate.toStringAsFixed(0)}% incl. GST (${_formatInr(gstPerUnit)})',
                    accent: netProfitPerUnit >= 0 ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                  ),
                  _MetricTile(
                    width: w,
                    label: 'Profit Margin %',
                    value: '${marginPercent.toStringAsFixed(1)}%',
                    sub: discountPercent > 0 ? 'Buyer sees $discountPercent% OFF MRP' : 'Full selling price',
                    accent: healthFg,
                  ),
                  _MetricTile(
                    width: w,
                    label: 'Capital Deployed',
                    value: _formatInr(totalInvestment),
                    sub: 'Across $totalStock units stock',
                    accent: cs.primary,
                  ),
                  _MetricTile(
                    width: w,
                    label: 'Projected Net Profit',
                    value: _formatInr(totalPotentialProfit),
                    sub: 'Est. revenue ${_formatInr(totalRevenue)}',
                    accent: totalPotentialProfit >= 0 ? const Color(0xFF0F766E) : const Color(0xFFB91C1C),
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

class _MetricTile extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final String sub;
  final Color accent;

  const _MetricTile({
    required this.width,
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: accent)),
          const SizedBox(height: 3),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
