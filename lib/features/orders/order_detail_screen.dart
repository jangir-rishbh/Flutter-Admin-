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
  Map<String, dynamic>? _order;
  bool _loading = true;
  bool _acting = false;
  final _noteCtrl = TextEditingController();
  final _carrierCtrl = TextEditingController();
  final _trackingCtrl = TextEditingController();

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
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.dio.get('/admin/orders/${widget.orderId}');
      final json = ApiClient.unwrapMap(res);
      if (mounted) setState(() => _order = Map<String, dynamic>.from((json['data'] as Map?) ?? {}));
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load order: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.patch(
        '/admin/orders/${widget.orderId}/status',
        data: {'orderStatus': newStatus},
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _order = Map<String, dynamic>.from(json['data'] as Map));
        showAppToast(context, 'Order status updated to $newStatus');
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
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
      if (mounted) showAppToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _addShipment() async {
    if (_trackingCtrl.text.trim().isEmpty) {
      showAppToast(context, 'Tracking number is required', isError: true);
      return;
    }
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.post(
        '/admin/orders/${widget.orderId}/shipment',
        data: {
          'carrier': _carrierCtrl.text.trim().isEmpty ? 'Courier' : _carrierCtrl.text.trim(),
          'trackingNumber': _trackingCtrl.text.trim(),
        },
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _order = Map<String, dynamic>.from(json['data'] as Map));
        _carrierCtrl.clear();
        _trackingCtrl.clear();
        showAppToast(context, 'Shipment updated & order marked Shipped');
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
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
        showAppToast(context, 'Admin note added');
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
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
                        // Top Status Actions Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 12,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text('Order Status: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                    StatusBadge(status: (o['orderStatus'] ?? 'Placed').toString()),
                                    const SizedBox(width: 16),
                                    const Text('Payment: ', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                    StatusBadge(status: (o['paymentStatus'] ?? 'Pending').toString()),
                                  ],
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final st in ['Confirmed', 'Shipped', 'Delivered', 'Cancelled'])
                                      OutlinedButton(
                                        onPressed: _acting ? null : () => _updateStatus(st),
                                        child: Text('Mark $st'),
                                      ),
                                    if ((o['paymentStatus'] ?? '').toString().toLowerCase() != 'paid')
                                      ElevatedButton(
                                        onPressed: _acting ? null : _markCodPaid,
                                        child: const Text('Mark Paid (COD)'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Items & Customer Split
                        LayoutBuilder(
                          builder: (context, c) {
                            final wide = c.maxWidth >= 900;
                            final leftCol = Column(
                              children: [
                                _buildItemsCard(o),
                                const SizedBox(height: 18),
                                _buildTimelineCard(o),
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

  Widget _buildItemsCard(Map<String, dynamic> o) {
    final items = (o['products'] as List?) ?? [];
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
              final c = context.colors;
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
                            'Size: ${it['selectedSize']} • Color: ${it['selectedColor']} • Qty: ${it['quantity']}',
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
                const Text('Order Total', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                Text(
                  AppConfig.formatInr(o['totalAmount'] as num? ?? 0),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: context.colors.primary),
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
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Timeline', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            ...timeline.reversed.map((raw) {
              final ev = raw as Map;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
                          Text((ev['message'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          Text(
                            '${ev['actor'] ?? 'System'} • ${AppConfig.formatDate(ev['createdAt']?.toString())}',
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
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> o) {
    final ship = (o['shipment'] as Map?) ?? {};
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Dispatch & Tracking', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            if (ship['trackingNumber'] != null) ...[
              const SizedBox(height: 8),
              Text('Carrier: ${ship['carrier'] ?? '—'}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              Text('Tracking: ${ship['trackingNumber']}', style: TextStyle(fontSize: 12.5, color: c.primary)),
            ],
            const SizedBox(height: 12),
            TextField(controller: _carrierCtrl, decoration: const InputDecoration(labelText: 'Courier / Carrier')),
            const SizedBox(height: 10),
            TextField(controller: _trackingCtrl, decoration: const InputDecoration(labelText: 'Tracking Number')),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _acting ? null : _addShipment,
                child: const Text('Save Shipment & Mark Shipped'),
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
            ...notes.map((raw) {
              final n = raw as Map;
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: c.surfaceSubtle, borderRadius: BorderRadius.circular(8)),
                child: Text((n['content'] ?? '').toString(), style: const TextStyle(fontSize: 12.5)),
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
