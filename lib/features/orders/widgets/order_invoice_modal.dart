import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/web_interop.dart';

/// Next.js parity GST Tax Invoice & 4x6 Thermal Shipping Label modal
/// with printable HTML export via `window.__mbPrintHtml`.
Future<void> showOrderInvoiceModal(
  BuildContext context,
  Map<String, dynamic> order, {
  bool startAsLabel = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _OrderInvoiceDialog(order: order, startAsLabel: startAsLabel),
  );
}

class _OrderInvoiceDialog extends StatefulWidget {
  final Map<String, dynamic> order;
  final bool startAsLabel;

  const _OrderInvoiceDialog({required this.order, required this.startAsLabel});

  @override
  State<_OrderInvoiceDialog> createState() => _OrderInvoiceDialogState();
}

class _OrderInvoiceDialogState extends State<_OrderInvoiceDialog> {
  late bool _isLabel = widget.startAsLabel;

  static const _esc = HtmlEscape();
  String _h(dynamic val) => _esc.convert((val ?? '').toString());

  String _buildPrintableHtml() {
    final o = widget.order;
    final cust = (o['customer'] as Map?) ?? {};
    final addr = (o['shippingAddress'] as Map?) ?? {};
    final ship = (o['shipment'] as Map?) ?? {};
    final items = (o['products'] as List?) ?? [];
    final orderNo = _h(o['orderNumber'] ?? '#${o['id'] ?? ''}');
    final dateStr = _h(AppConfig.formatDate(o['createdAt']?.toString()));
    final custName = _h((addr['fullName'] ?? cust['name'] ?? 'Customer').toString());
    final custPhone = _h((addr['phone'] ?? cust['phone'] ?? '').toString());
    final custEmail = _h(cust['email'] ?? '');
    final addrLine = _h('${addr['address_line1'] ?? ''} ${addr['address_line2'] ?? ''}'.trim());
    final cityStatePin = _h('${addr['city'] ?? ''}, ${addr['state'] ?? ''} - ${addr['pincode'] ?? ''}');
    final totalAmt = (o['totalAmount'] as num?) ?? 0;
    final totalRefunded = (o['totalRefunded'] as num?)?.toDouble() ?? 0.0;
    final payMethodRaw = (o['paymentMethod'] ?? 'Prepaid').toString();
    final payStatusRaw = (o['paymentStatus'] ?? 'Pending').toString();
    final payMethod = _h(payMethodRaw.toUpperCase());
    final payStatus = _h(payStatusRaw);
    final isCodCollect = payMethodRaw.toLowerCase() == 'cod' && payStatusRaw.toLowerCase() == 'pending';
    final labelPayBadge = isCodCollect ? 'COD • COLLECT CASH' : 'PREPAID • DO NOT COLLECT';
    final labelAmountText = isCodCollect
        ? 'COD Collect: ${_h(AppConfig.formatInr(totalAmt))}'
        : 'Declared Value: ${_h(AppConfig.formatInr(totalAmt))}';

    if (_isLabel) {
      final totalQty = items.fold<int>(0, (sum, raw) => sum + (((raw as Map)['quantity'] as num?)?.toInt() ?? 1));
      return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <title>Shipping Label - $orderNo</title>
  <style>
    body { font-family: Arial, sans-serif; padding: 16px; color: #111827; }
    .label { width: 380px; border: 2px solid #111827; padding: 14px; margin: 0 auto; }
    .row { display: flex; justify-content: space-between; align-items: center; border-bottom: 1.5px solid #111827; padding-bottom: 8px; margin-bottom: 10px; }
    .badge { border: 1.5px solid #111827; padding: 3px 8px; font-weight: 800; font-size: 12px; }
    .sec-title { font-size: 10px; font-weight: 700; color: #6B7280; letter-spacing: 0.7px; margin-bottom: 3px; }
    .addr { font-size: 13px; line-height: 1.45; margin-bottom: 12px; }
    .meta { font-size: 12px; border-top: 1px dashed #9CA3AF; padding-top: 8px; }
    @media print { body { padding: 0; } }
  </style>
</head>
<body>
  <div class="label">
    <div class="row">
      <div>
        <div style="font-weight:900;font-size:15px;">MA BABA CLOTH STORE</div>
        <div style="font-size:11px;color:#4B5563;">Order: $orderNo</div>
      </div>
      <div class="badge">$labelPayBadge</div>
    </div>
    <div class="sec-title">SHIP TO:</div>
    <div class="addr">
      <strong>$custName</strong><br/>
      $addrLine<br/>
      $cityStatePin<br/>
      ${custPhone.isNotEmpty ? 'Phone: $custPhone<br/>' : ''}
    </div>
    <div class="meta">
      <div><strong>Carrier:</strong> ${_h(ship['carrier'] ?? 'Standard Courier')}</div>
      <div><strong>AWB / Tracking:</strong> ${_h(ship['trackingNumber'] ?? 'Pending Dispatch')}</div>
      <div><strong>Items:</strong> ${items.length} line(s) ($totalQty qty) &bull; <strong>$labelAmountText</strong></div>
    </div>
  </div>
</body>
</html>''';
    }

    final itemRows = items.map((raw) {
      final it = raw as Map;
      final qty = (it['quantity'] as num?)?.toInt() ?? 1;
      final lineTotal = (it['lineTotal'] as num?) ?? 0;
      final rawColor = (it['selectedColor'] ?? '').toString().trim();
      final colorLabel = (rawColor.isNotEmpty && rawColor != 'Default') ? ' &bull; Color: ${_h(rawColor)}' : '';
      return '''
<tr>
  <td style="padding:8px;border-bottom:1px solid #E5E7EB;">
    <strong>${_h(it['title'] ?? '')}</strong><br/>
    <span style="font-size:11px;color:#6B7280;">Size: ${_h(it['selectedSize'] ?? '-')}$colorLabel</span>
  </td>
  <td style="padding:8px;border-bottom:1px solid #E5E7EB;text-align:center;">$qty</td>
  <td style="padding:8px;border-bottom:1px solid #E5E7EB;text-align:right;font-weight:700;">${_h(AppConfig.formatInr(lineTotal))}</td>
</tr>''';
    }).join('\n');

    final subtotalAmt = (o['subtotal'] as num?) ??
        items.fold<double>(0, (sum, raw) => sum + (((raw as Map)['lineTotal'] as num?)?.toDouble() ?? 0));
    final shippingAmt = (o['shippingFee'] as num?)?.toDouble() ??
        (totalAmt > subtotalAmt ? (totalAmt - subtotalAmt).toDouble() : 0.0);
    final codAmt = (o['codFee'] as num?)?.toDouble() ?? 0.0;
    final taxableBase = subtotalAmt / 1.05;
    final gstAmt = subtotalAmt - taxableBase;

    return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8" />
  <title>Tax Invoice - $orderNo</title>
  <style>
    body { font-family: Arial, sans-serif; color: #111827; padding: 24px; max-width: 780px; margin: 0 auto; }
    .hdr { display: flex; justify-content: space-between; border-bottom: 2px solid #111827; padding-bottom: 14px; margin-bottom: 18px; }
    table { width: 100%; border-collapse: collapse; margin-top: 14px; }
    th { background: #F3F4F6; text-align: left; padding: 9px 8px; font-size: 12px; border-bottom: 1.5px solid #D1D5DB; }
    .totals { margin-top: 18px; margin-left: auto; width: 280px; font-size: 13px; }
    .totals div { display: flex; justify-content: space-between; padding: 4px 0; }
    .grand { border-top: 2px solid #111827; margin-top: 6px; padding-top: 8px !important; font-weight: 900; font-size: 15px; }
  </style>
</head>
<body>
  <div class="hdr">
    <div>
      <div style="font-size:20px;font-weight:900;">TAX INVOICE</div>
      <div style="font-size:13px;font-weight:700;margin-top:4px;">Ma Baba Cloth Store</div>
      <div style="font-size:11.5px;color:#4B5563;">GSTIN: 08AABCM1234F1Z8 &bull; support@mababaclothing.com</div>
    </div>
    <div style="text-align:right;font-size:12.5px;">
      <div><strong>Invoice / Order:</strong> $orderNo</div>
      <div><strong>Date:</strong> $dateStr</div>
      <div><strong>Payment:</strong> $payMethod ($payStatus)</div>
    </div>
  </div>
  <div style="display:flex;justify-content:space-between;gap:20px;font-size:12.5px;margin-bottom:12px;">
    <div>
      <div style="font-weight:700;color:#6B7280;font-size:11px;">BILLED &amp; SHIPPED TO</div>
      <strong>$custName</strong><br/>
      $addrLine<br/>
      $cityStatePin<br/>
      ${custPhone.isNotEmpty ? 'Phone: $custPhone<br/>' : ''}
      ${custEmail.isNotEmpty ? 'Email: $custEmail' : ''}
    </div>
    <div style="text-align:right;">
      <div style="font-weight:700;color:#6B7280;font-size:11px;">DISPATCH INFO</div>
      Carrier: ${_h(ship['carrier'] ?? 'Not assigned')}<br/>
      Tracking: ${_h(ship['trackingNumber'] ?? '-')}
    </div>
  </div>
  <table>
    <thead>
      <tr>
        <th>Product Description</th>
        <th style="text-align:center;">Qty</th>
        <th style="text-align:right;">Amount</th>
      </tr>
    </thead>
    <tbody>
      $itemRows
    </tbody>
  </table>
  <div class="totals">
    <div><span>Items Subtotal</span><span>${_h(AppConfig.formatInr(subtotalAmt))}</span></div>
    <div><span>Delivery Fee</span><span>${shippingAmt > 0 ? _h(AppConfig.formatInr(shippingAmt)) : 'FREE'}</span></div>
    ${codAmt > 0 ? '<div><span>COD Handling Fee</span><span>${_h(AppConfig.formatInr(codAmt))}</span></div>' : ''}
    <div><span>Taxable Value (Excl. 5% GST)</span><span>${_h(AppConfig.formatInr(taxableBase))}</span></div>
    <div><span>CGST + SGST (5% Incl.)</span><span>${_h(AppConfig.formatInr(gstAmt))}</span></div>
    <div class="grand"><span>Grand Total</span><span>${_h(AppConfig.formatInr(totalAmt))}</span></div>
    ${totalRefunded > 0 ? '<div style="color:#9333EA;font-weight:700;"><span>Refund Issued</span><span>- ${_h(AppConfig.formatInr(totalRefunded))}</span></div>' : ''}
  </div>
  <p style="margin-top:26px;font-size:11px;color:#6B7280;text-align:center;">Thank you for shopping with Ma Baba Cloth Store. This is a computer-generated invoice.</p>
</body>
</html>''';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final o = widget.order;
    final cust = (o['customer'] as Map?) ?? {};
    final addr = (o['shippingAddress'] as Map?) ?? {};
    final ship = (o['shipment'] as Map?) ?? {};
    final items = (o['products'] as List?) ?? [];
    final totalAmt = (o['totalAmount'] as num?) ?? 0;

    return AlertDialog(
      title: Row(
        children: [
          Icon(_isLabel ? Icons.local_shipping_outlined : Icons.receipt_long_outlined, color: cs.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isLabel ? 'Thermal Shipping Label (4×6)' : 'GST Tax Invoice',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 660,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Tax Invoice')),
                  ButtonSegment(value: true, label: Text('Shipping Label')),
                ],
                selected: {_isLabel},
                onSelectionChanged: (s) => setState(() => _isLabel = s.first),
              ),
              const SizedBox(height: 14),
              Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: _isLabel
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('MA BABA CLOTH STORE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                                Text('Order ${o['orderNumber']}', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: cs.onSurface, width: 1.5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              ((o['paymentMethod'] ?? '').toString().toLowerCase() == 'cod' &&
                                      (o['paymentStatus'] ?? '').toString().toLowerCase() == 'pending')
                                  ? 'COD • COLLECT CASH'
                                  : 'PREPAID • DO NOT COLLECT',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 22),
                      Text('SHIP TO', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Text((addr['fullName'] ?? cust['name'] ?? 'Customer').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      Text('${addr['address_line1'] ?? ''} ${addr['address_line2'] ?? ''}'.trim()),
                      Text('${addr['city'] ?? ''}, ${addr['state'] ?? ''} - ${addr['pincode'] ?? ''}'),
                      if ((addr['phone'] ?? cust['phone'] ?? '').toString().isNotEmpty)
                        Text('Phone: ${addr['phone'] ?? cust['phone']}'),
                      const Divider(height: 22),
                      Text('Carrier: ${ship['carrier'] ?? 'Standard Courier'} • Tracking: ${ship['trackingNumber'] ?? 'Pending Dispatch'}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                          ((o['paymentMethod'] ?? '').toString().toLowerCase() == 'cod' &&
                                  (o['paymentStatus'] ?? '').toString().toLowerCase() == 'pending')
                              ? 'Items: ${items.length} line(s) • Collect COD: ${AppConfig.formatInr(totalAmt)}'
                              : 'Items: ${items.length} line(s) • Declared Value (Prepaid): ${AppConfig.formatInr(totalAmt)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('TAX INVOICE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                                const Text('Ma Baba Cloth Store', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                Text('GSTIN: 08AABCM1234F1Z8 • support@mababaclothing.com', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Order: ${o['orderNumber']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('Date: ${AppConfig.formatDate(o['createdAt']?.toString())}', style: const TextStyle(fontSize: 12)),
                                Text('${o['paymentMethod'] ?? 'Prepaid'} (${o['paymentStatus'] ?? 'Pending'})',
                                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text('BILLED & SHIPPED TO', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Text((addr['fullName'] ?? cust['name'] ?? 'Customer').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${addr['address_line1'] ?? ''} ${addr['address_line2'] ?? ''}\n${addr['city'] ?? ''}, ${addr['state'] ?? ''} - ${addr['pincode'] ?? ''}',
                          style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 16),
                      ...items.map((raw) {
                        final it = raw as Map;
                        final col = (it['selectedColor'] ?? '').toString().trim();
                        final meta = [
                          if ((it['selectedSize'] ?? '').toString().isNotEmpty) '${it['selectedSize']}',
                          if (col.isNotEmpty && col != 'Default') col,
                        ].join(' / ');
                        return Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)))),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${it['title']}${meta.isNotEmpty ? ' ($meta)' : ''} × ${it['quantity']}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              ),
                              Text(AppConfig.formatInr(it['lineTotal'] as num? ?? 0),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                      Builder(
                        builder: (_) {
                          final sub = (o['subtotal'] as num?)?.toDouble() ??
                              items.fold<double>(0, (sum, raw) => sum + (((raw as Map)['lineTotal'] as num?)?.toDouble() ?? 0));
                          final shipFee = (o['shippingFee'] as num?)?.toDouble() ??
                              (totalAmt > sub ? (totalAmt - sub).toDouble() : 0.0);
                          final codFee = (o['codFee'] as num?)?.toDouble() ?? 0.0;
                          final refundedAmt = (o['totalRefunded'] as num?)?.toDouble() ?? 0.0;
                          final taxBase = sub / 1.05;
                          final gstVal = sub - taxBase;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Taxable Value (Excl. 5% GST): ${AppConfig.formatInr(taxBase)}',
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                              Text('CGST + SGST (5% Incl.): ${AppConfig.formatInr(gstVal)}',
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                              const SizedBox(height: 2),
                              Text('Items Subtotal: ${AppConfig.formatInr(sub)}',
                                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                              const SizedBox(height: 3),
                              Text('Delivery Fee: ${shipFee > 0 ? AppConfig.formatInr(shipFee) : 'FREE'}',
                                  style: TextStyle(fontSize: 12.5, color: shipFee > 0 ? cs.onSurfaceVariant : Colors.green.shade700, fontWeight: FontWeight.w600)),
                              if (codFee > 0) ...[
                                const SizedBox(height: 3),
                                Text('COD Handling Fee: ${AppConfig.formatInr(codFee)}',
                                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                'Grand Total (Incl. 5% GST): ${AppConfig.formatInr(totalAmt)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: cs.primary),
                              ),
                              if (refundedAmt > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Refund Issued: - ${AppConfig.formatInr(refundedAmt)}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF9333EA)),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
          ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
        ElevatedButton.icon(
          onPressed: () {
            final ok = printHtmlInBrowser(_buildPrintableHtml());
            if (!ok) {
              showAppToast(context, 'Browser blocked print popup or desktop platform active — please allow popups.', isError: true);
            }
          },
          icon: const Icon(Icons.print_outlined, size: 16),
          label: Text(_isLabel ? 'Print Shipping Label' : 'Print Tax Invoice'),
        ),
      ],
    );
  }
}
