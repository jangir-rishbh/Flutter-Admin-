import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/status_badge.dart';
import 'widgets/order_invoice_modal.dart';

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static const List<({String name, String urlTemplate})> _courierPresets = [
    (name: 'Delhivery', urlTemplate: 'https://www.delhivery.com/track-v2/package/{awb}'),
    (name: 'Shadowfax', urlTemplate: 'https://tracker.shadowfax.in/#/track/{awb}'),
    (name: 'BlueDart', urlTemplate: 'https://www.bluedart.com/tracking?trackFor=0&trackNo={awb}'),
    (name: 'Xpressbees', urlTemplate: 'https://www.xpressbees.com/shipment/tracking?awbNo={awb}'),
    (name: 'DTDC', urlTemplate: 'https://www.dtdc.in/trace.asp'),
    (name: 'Shiprocket', urlTemplate: 'https://www.shiprocket.in/shipment-tracking/'),
    (name: 'India Post', urlTemplate: 'https://www.indiapost.gov.in/_layouts/15/dop.portal.tracking/trackconsignment.aspx'),
  ];

  static const List<String> _milestoneSteps = [
    'Placed',
    'Confirmed',
    'Shipped',
    'Out for Delivery',
    'Delivered',
  ];

  Map<String, dynamic>? _order;
  bool _loading = true;
  bool _acting = false;
  bool _trackingUrlEdited = false;

  final _noteCtrl = TextEditingController();
  final _carrierCtrl = TextEditingController();
  final _trackingCtrl = TextEditingController();
  final _trackingUrlCtrl = TextEditingController();
  final _estDeliveryCtrl = TextEditingController();
  final _dispatchNoteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _carrierCtrl.dispose();
    _trackingCtrl.dispose();
    _trackingUrlCtrl.dispose();
    _estDeliveryCtrl.dispose();
    _dispatchNoteCtrl.dispose();
    super.dispose();
  }

  void _syncShipmentControllers(Map<String, dynamic> data) {
    final ship = (data['shipment'] as Map?) ?? {};
    _carrierCtrl.text = (ship['carrier'] ?? '').toString();
    _trackingCtrl.text = (ship['trackingNumber'] ?? '').toString();
    _trackingUrlCtrl.text = (ship['trackingUrl'] ?? '').toString();
    _estDeliveryCtrl.text = (ship['estimatedDelivery'] ?? '').toString();
    _dispatchNoteCtrl.text = (ship['dispatchNote'] ?? '').toString();
    _trackingUrlEdited = _trackingUrlCtrl.text.trim().isNotEmpty;
  }

  String _autoTrackingUrl(String carrier, String awb) {
    final cleanAwb = awb.trim();
    if (cleanAwb.isEmpty) return '';
    final match = _courierPresets
        .where((c) => c.name.toLowerCase() == carrier.trim().toLowerCase())
        .firstOrNull;
    if (match == null) return '';
    return match.urlTemplate.replaceAll('{awb}', Uri.encodeComponent(cleanAwb));
  }

  void _maybeRefreshAutoUrl() {
    if (_trackingUrlEdited && _trackingUrlCtrl.text.trim().isNotEmpty) return;
    final generated = _autoTrackingUrl(_carrierCtrl.text, _trackingCtrl.text);
    if (generated.isNotEmpty) {
      _trackingUrlCtrl.text = generated;
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/orders/${widget.orderId}');
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      if (mounted) {
        setState(() {
          _order = data;
          _syncShipmentControllers(data);
        });
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String newStatus, {String? note}) async {
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.patch(
        '/admin/orders/${widget.orderId}/status',
        data: {
          'orderStatus': newStatus,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
      final json = ApiClient.unwrapMap(res);
      final updated = Map<String, dynamic>.from(json['data'] as Map);
      if (mounted) {
        setState(() {
          _order = updated;
          _syncShipmentControllers(updated);
        });
        showAppToast(context, 'Order status updated to $newStatus');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _confirmAndCancel() async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cancelling this order will automatically restock all ordered items back into inventory.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Cancellation Reason (Optional)',
                  hintText: 'e.g. Customer requested cancel, out of stock',
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep Order')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Cancel & Restock'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed == true) {
      await _updateStatus('Cancelled', note: reason);
    }
  }

  Future<void> _openRefundDialog(Map<String, dynamic> o) async {
    final remaining = (o['refundableRemaining'] as num?)?.toDouble() ??
        ((o['totalAmount'] as num?)?.toDouble() ?? 0.0);
    if (remaining <= 0) {
      showAppToast(context, 'Full order amount has already been refunded.', isError: true);
      return;
    }
    final amountCtrl = TextEditingController(text: remaining.toStringAsFixed(0));
    final reasonCtrl = TextEditingController(text: 'Return / Cancellation Refund');

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Order Refund', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Remaining refundable balance: ${AppConfig.formatInr(remaining)}',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: ctx.colors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Refund Amount (₹) *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Refund Reason *'),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Record Refund')),
        ],
      ),
    );

    final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final reason = reasonCtrl.text.trim();
    amountCtrl.dispose();
    reasonCtrl.dispose();

    if (submitted != true) return;
    if (amt <= 0 || amt > remaining + 0.01) {
      if (mounted) {
        showAppToast(context, 'Enter a valid refund amount up to ${AppConfig.formatInr(remaining)}.', isError: true);
      }
      return;
    }

    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.post(
        '/admin/orders/${widget.orderId}/refund',
        data: {
          'amount': amt,
          'reason': reason.isEmpty ? 'Admin refund' : reason,
        },
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _order = Map<String, dynamic>.from(json['data'] as Map));
        showAppToast(context, 'Refund of ${AppConfig.formatInr(amt)} recorded');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _markCodPaid() async {
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.post('/admin/orders/${widget.orderId}/cod');
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _order = Map<String, dynamic>.from(json['data'] as Map));
        showAppToast(context, 'COD payment marked as Paid');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _addShipment() async {
    final carrier = _carrierCtrl.text.trim();
    final tracking = _trackingCtrl.text.trim();
    if (tracking.isEmpty) {
      showAppToast(context, 'Tracking / AWB number is required.', isError: true);
      return;
    }
    setState(() => _acting = true);
    try {
      final finalCarrier = carrier.isEmpty ? 'Courier' : carrier;
      final urlText = _trackingUrlCtrl.text.trim().isNotEmpty
          ? _trackingUrlCtrl.text.trim()
          : _autoTrackingUrl(finalCarrier, tracking);
      final res = await ApiClient.instance.dio.post(
        '/admin/orders/${widget.orderId}/shipment',
        data: {
          'carrier': finalCarrier,
          'trackingNumber': tracking,
          if (urlText.isNotEmpty) 'trackingUrl': urlText,
          if (_estDeliveryCtrl.text.trim().isNotEmpty) 'estimatedDelivery': _estDeliveryCtrl.text.trim(),
          if (_dispatchNoteCtrl.text.trim().isNotEmpty) 'dispatchNote': _dispatchNoteCtrl.text.trim(),
        },
      );
      final json = ApiClient.unwrapMap(res);
      final updated = Map<String, dynamic>.from(json['data'] as Map);
      if (mounted) {
        setState(() {
          _order = updated;
          _syncShipmentControllers(updated);
        });
        showAppToast(context, 'Shipment saved & timeline synced');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _addNote() async {
    final txt = _noteCtrl.text.trim();
    if (txt.isEmpty) return;
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.post(
        '/admin/orders/${widget.orderId}/notes',
        data: {'content': txt, 'isPrivate': true},
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _order = Map<String, dynamic>.from(json['data'] as Map));
        _noteCtrl.clear();
        showAppToast(context, 'Internal note added');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;

    return Column(
      children: [
        AdminPageHeader(
          title: o != null ? 'Order ${o['orderNumber']}' : 'Order #${widget.orderId}',
          subtitle: o != null ? 'Placed on ${AppConfig.formatDate(o['createdAt']?.toString())}' : 'Order details & fulfillment',
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go('/orders'),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('All Orders'),
            ),
            if (o != null) ...[
              OutlinedButton.icon(
                onPressed: () => showOrderInvoiceModal(context, o),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: const Text('Tax Invoice'),
              ),
              OutlinedButton.icon(
                onPressed: () => showOrderInvoiceModal(context, o, startAsLabel: true),
                icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                label: const Text('Shipping Label'),
              ),
            ],
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : o == null
                  ? const Center(child: Text('Order not found'))
                  : ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        _buildTopActionCard(o),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, c) {
                            final wide = c.maxWidth >= 900;
                            final leftCol = Column(
                              children: [
                                _buildItemsCard(o),
                                const SizedBox(height: 18),
                                _buildTimelineCard(o),
                                if (((o['refunds'] as List?) ?? []).isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  _buildRefundsCard(o),
                                ],
                              ],
                            );
                            final rightCol = Column(
                              children: [
                                _buildCustomerCard(o),
                                const SizedBox(height: 18),
                                _buildShipmentCard(o),
                                const SizedBox(height: 18),
                                _buildNotesCard(o),
                              ],
                            );
                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 2, child: leftCol),
                                  const SizedBox(width: 20),
                                  Expanded(flex: 1, child: rightCol),
                                ],
                              );
                            }
                            return Column(children: [leftCol, const SizedBox(height: 18), rightCol]);
                          },
                        ),
                      ],
                    ),
        ),
      ],
    );
  }

  Widget _buildTopActionCard(Map<String, dynamic> o) {
    final status = (o['orderStatus'] ?? 'Placed').toString();
    final norm = status.trim().toLowerCase();
    final payStatus = (o['paymentStatus'] ?? 'Pending').toString();
    final remaining = (o['refundableRemaining'] as num?)?.toDouble() ?? 0.0;

    final canConfirm = norm == 'pending' || norm == 'placed';
    final canShip = norm == 'pending' || norm == 'placed' || norm == 'confirmed';
    final canOutForDeliv = norm == 'shipped';
    final canDeliver = norm == 'shipped' || norm == 'out for delivery' || norm == 'return requested';
    final canCancel = !['delivered', 'cancelled', 'refunded', 'return requested'].contains(norm);
    final canRefund = remaining > 0 &&
        ['paid', 'partially refunded'].contains(payStatus.toLowerCase()) &&
        ['delivered', 'cancelled', 'return requested'].contains(norm);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 14,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Order Status: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    StatusBadge(status: status),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Payment (${o['paymentMethod'] ?? 'COD'}): ',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    StatusBadge(status: payStatus),
                  ],
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canConfirm)
                  ElevatedButton.icon(
                    onPressed: _acting ? null : () => _updateStatus('Confirmed'),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Confirm Order'),
                  ),
                if (canShip)
                  OutlinedButton.icon(
                    onPressed: _acting ? null : () => _updateStatus('Shipped'),
                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: const Text('Mark Shipped'),
                  ),
                if (canOutForDeliv)
                  ElevatedButton.icon(
                    onPressed: _acting ? null : () => _updateStatus('Out for Delivery'),
                    icon: const Icon(Icons.directions_bike_outlined, size: 16),
                    label: const Text('Out for Delivery'),
                  ),
                if (canDeliver)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                    onPressed: _acting ? null : () => _updateStatus('Delivered'),
                    icon: const Icon(Icons.done_all_rounded, size: 16),
                    label: const Text('Mark Delivered'),
                  ),
                if (payStatus.toLowerCase() == 'pending')
                  ElevatedButton(
                    onPressed: _acting ? null : _markCodPaid,
                    child: const Text('Mark Paid (COD)'),
                  ),
                if (canRefund)
                  OutlinedButton.icon(
                    onPressed: _acting ? null : () => _openRefundDialog(o),
                    icon: const Icon(Icons.currency_rupee_rounded, size: 15),
                    label: const Text('Record Refund'),
                  ),
                if (canCancel)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: _acting ? null : _confirmAndCancel,
                    child: const Text('Cancel Order'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsCard(Map<String, dynamic> o) {
    final items = (o['products'] as List?) ?? [];
    final subtotal = (o['subtotal'] as num?)?.toDouble() ?? 0.0;
    final total = (o['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final shippingFee = (o['shippingFee'] as num?)?.toDouble() ??
        (total > subtotal ? (total - subtotal) : 0.0);
    final refunded = (o['totalRefunded'] as num?)?.toDouble() ?? 0.0;
    final c = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ordered Items (${items.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            ...items.map((raw) {
              final it = raw as Map;
              final img = AppConfig.cloudinaryThumb(it['image']?.toString());
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.border))),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: img.isNotEmpty
                          ? Image.network(img, width: 48, height: 56, fit: BoxFit.cover)
                          : Container(width: 48, height: 56, color: c.surfaceSubtle),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((it['title'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(
                            'Size: ${it['selectedSize']} • Color: ${it['selectedColor']} • Qty: ${it['quantity']} × ${AppConfig.formatInr(it['price'] as num? ?? 0)}',
                            style: TextStyle(fontSize: 12, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      AppConfig.formatInr(it['lineTotal'] as num? ?? 0),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Items Subtotal', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                Text(AppConfig.formatInr(subtotal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Delivery Fee', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                Text(
                  shippingFee > 0 ? AppConfig.formatInr(shippingFee) : 'FREE',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: shippingFee > 0 ? c.textPrimary : AppColors.success,
                  ),
                ),
              ],
            ),
            if (refunded > 0) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Refunded', style: TextStyle(fontSize: 12.5, color: AppColors.danger)),
                  Text('- ${AppConfig.formatInr(refunded)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.danger)),
                ],
              ),
            ],
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Order Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                Text(
                  AppConfig.formatInr(total),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.primary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineCard(Map<String, dynamic> o) {
    final timeline = (o['timeline'] as List?) ?? [];
    final currStatus = (o['orderStatus'] ?? 'Placed').toString();
    final currIdx = _milestoneSteps.indexWhere((s) => s.toLowerCase() == currStatus.toLowerCase());
    final isTerminal = ['cancelled', 'refunded', 'return requested'].contains(currStatus.toLowerCase());
    final c = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Progress & Audit Timeline', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            if (!isTerminal)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_milestoneSteps.length, (i) {
                    final label = _milestoneSteps[i];
                    final done = currIdx >= 0 && i <= currIdx;
                    final isLast = i == _milestoneSteps.length - 1;
                    return Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: done ? c.primary.withValues(alpha: 0.14) : c.surfaceSubtle,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: done ? c.primary : c.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                done ? Icons.check_circle : Icons.radio_button_unchecked,
                                size: 14,
                                color: done ? c.primary : c.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                                  color: done ? c.primary : c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isLast)
                          Container(
                            width: 18,
                            height: 2,
                            color: (currIdx > i) ? c.primary : c.border,
                          ),
                      ],
                    );
                  }),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Current State: $currStatus',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.danger),
                ),
              ),
            const Divider(height: 24),
            ...timeline.reversed.map((raw) {
              final ev = raw as Map;
              final st = (ev['status'] ?? '').toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      height: 8,
                      width: 8,
                      decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (st.isNotEmpty) StatusBadge(status: st),
                              Text((ev['message'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${(ev['actor'] ?? 'System').toString().toUpperCase()} • ${AppConfig.formatDate(ev['createdAt']?.toString())}',
                            style: TextStyle(fontSize: 11, color: c.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRefundsCard(Map<String, dynamic> o) {
    final refunds = (o['refunds'] as List?) ?? [];
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Refund History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...refunds.map((raw) {
              final r = raw as Map;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppConfig.formatInr(r['amount'] as num? ?? 0),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          Text((r['reason'] ?? '').toString(),
                              style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                        ],
                      ),
                    ),
                    StatusBadge(status: (r['status'] ?? 'Success').toString()),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerCard(Map<String, dynamic> o) {
    final cust = (o['customer'] as Map?) ?? {};
    final addr = (o['shippingAddress'] as Map?) ?? {};
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Customer & Shipping', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text((cust['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
            Text((cust['email'] ?? '').toString(), style: TextStyle(fontSize: 12, color: c.textMuted)),
            Text((cust['phone'] ?? '').toString(), style: TextStyle(fontSize: 12, color: c.textMuted)),
            const Divider(height: 22),
            Text((addr['fullName'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 3),
            Text(
              '${addr['address_line1'] ?? ''} ${addr['address_line2'] ?? ''}\n${addr['city'] ?? ''}, ${addr['state'] ?? ''} - ${addr['pincode'] ?? ''}',
              style: TextStyle(fontSize: 12.5, color: c.textSecondary, height: 1.4),
            ),
            if ((addr['phone'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Phone: ${addr['phone']}', style: TextStyle(fontSize: 12, color: c.textMuted)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> o) {
    final ship = (o['shipment'] as Map?) ?? {};
    final normStatus = (o['orderStatus'] ?? '').toString().toLowerCase();
    final isLocked = ['cancelled', 'refunded', 'return requested'].contains(normStatus);
    final hasTracking = (ship['trackingNumber'] ?? '').toString().trim().isNotEmpty;
    final c = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Dispatch & Tracking', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (hasTracking) StatusBadge(status: 'Shipped'),
              ],
            ),
            if (hasTracking) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Courier: ${ship['carrier'] ?? '—'}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text('AWB: ${ship['trackingNumber']}', style: TextStyle(fontSize: 12.5, color: c.primary)),
                    if ((ship['estimatedDelivery'] ?? '').toString().isNotEmpty)
                      Text('ETA: ${ship['estimatedDelivery']}', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text('Quick Courier Preset', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textMuted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _courierPresets.map((preset) {
                final selected = _carrierCtrl.text.trim().toLowerCase() == preset.name.toLowerCase();
                return ChoiceChip(
                  label: Text(preset.name, style: const TextStyle(fontSize: 11)),
                  selected: selected,
                  onSelected: isLocked
                      ? null
                      : (_) {
                          setState(() {
                            _carrierCtrl.text = preset.name;
                            _trackingUrlEdited = false;
                            _maybeRefreshAutoUrl();
                          });
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _carrierCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(labelText: 'Courier / Carrier *'),
              onChanged: (_) => _maybeRefreshAutoUrl(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _trackingCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(labelText: 'Tracking / AWB Number *'),
              onChanged: (_) => _maybeRefreshAutoUrl(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _trackingUrlCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(
                labelText: 'Courier Tracking URL (Auto-filled or Custom)',
                hintText: 'https://...',
              ),
              onChanged: (_) => _trackingUrlEdited = true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _estDeliveryCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(
                labelText: 'Estimated Delivery (Optional)',
                hintText: 'e.g. 05 Dec 2026',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dispatchNoteCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(
                labelText: 'Dispatch Note (Optional)',
                hintText: 'Packed in tamper-proof bag',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_acting || isLocked) ? null : _addShipment,
                icon: const Icon(Icons.local_shipping_outlined, size: 16),
                label: Text(hasTracking ? 'Update Shipment Tracking' : 'Save Shipment & Mark Shipped'),
              ),
            ),
            if (isLocked)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Shipment updates are locked for $normStatus orders.',
                  style: TextStyle(fontSize: 11, color: c.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesCard(Map<String, dynamic> o) {
    final notes = (o['notes'] as List?) ?? [];
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Internal Notes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (notes.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('No internal notes yet.', style: TextStyle(fontSize: 12, color: c.textMuted)),
              )
            else
              ...notes.map((raw) {
                final n = raw as Map;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: c.surfaceSubtle, borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text((n['content'] ?? '').toString(), style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 2),
                      Text(
                        '${n['author'] ?? 'Admin'} • ${AppConfig.formatDate(n['createdAt']?.toString())}',
                        style: TextStyle(fontSize: 10.5, color: c.textMuted),
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 8),
            TextField(controller: _noteCtrl, decoration: const InputDecoration(hintText: 'Add internal note...')),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _acting ? null : _addNote,
              child: const Text('Add Note'),
            ),
          ],
        ),
      ),
    );
  }
}
