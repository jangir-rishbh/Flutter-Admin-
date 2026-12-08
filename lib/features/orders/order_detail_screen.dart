import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/web_interop.dart';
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
  static const String _delhiveryTrackingTemplate = 'https://www.delhivery.com/track-v2/package/{awb}';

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
  bool _fetchingWaybill = false;
  bool _trackingUrlEdited = false;
  String? _loadError;
  bool _isNotFound = false;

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
    final rawCarrier = (ship['carrier'] ?? ship['courier'] ?? '').toString().trim();
    _carrierCtrl.text = rawCarrier.isEmpty ? 'Delhivery' : rawCarrier;
    _trackingCtrl.text = (ship['trackingNumber'] ?? '').toString();
    _trackingUrlCtrl.text = (ship['trackingUrl'] ?? '').toString();
    _estDeliveryCtrl.text = (ship['estimatedDelivery'] ?? '').toString();
    _dispatchNoteCtrl.text = (ship['dispatchNote'] ?? '').toString();
    _trackingUrlEdited = _trackingUrlCtrl.text.trim().isNotEmpty;
  }

  String _autoTrackingUrl(String carrier, String awb) {
    final cleanAwb = awb.trim();
    if (cleanAwb.isEmpty) return '';
    final cNorm = carrier.trim().toLowerCase();
    if (cNorm.isEmpty || cNorm == 'delhivery') {
      return _delhiveryTrackingTemplate.replaceAll('{awb}', Uri.encodeComponent(cleanAwb));
    }
    return '';
  }

  void _maybeRefreshAutoUrl() {
    if (_trackingUrlEdited && _trackingUrlCtrl.text.trim().isNotEmpty) return;
    final generated = _autoTrackingUrl(_carrierCtrl.text, _trackingCtrl.text);
    if (generated.isNotEmpty) {
      _trackingUrlCtrl.text = generated;
    }
  }

  void _copyText(String value, String label) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    Clipboard.setData(ClipboardData(text: trimmed));
    showAppToast(context, '$label copied');
  }

  Future<void> _pickEstimatedDeliveryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 4)),
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null && mounted) {
      final iso =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() => _estDeliveryCtrl.text = iso);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _isNotFound = false;
    });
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
      final is404 = e is ApiException && e.statusCode == 404;
      final msg = ApiClient.readableError(e);
      if (mounted) {
        setState(() {
          _isNotFound = is404;
          _loadError = msg;
        });
        showAppToast(context, msg, isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String newStatus, {String? note, bool shareNoteWithCustomer = false}) async {
    setState(() => _acting = true);
    try {
      final res = await ApiClient.instance.dio.patch(
        '/admin/orders/${widget.orderId}/status',
        data: {
          'orderStatus': newStatus,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          'shareNoteWithCustomer': shareNoteWithCustomer,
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

  Future<void> _handleShipButtonPressed(Map<String, dynamic> o) async {
    final ship = (o['shipment'] as Map?) ?? {};
    final hasTracking = (ship['trackingNumber'] ?? '').toString().trim().isNotEmpty;
    if (hasTracking) {
      await _updateStatus('Shipped');
      return;
    }
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Shipped Without AWB?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const SizedBox(
          width: 400,
          child: Text(
            'No courier tracking / AWB number is saved yet. Saving tracking details on the right automatically marks the order as Shipped.\n\nDo you still want to mark Shipped without AWB?',
            style: TextStyle(fontSize: 13),
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Add AWB First')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Mark Shipped Anyway')),
        ],
      ),
    );
    if (proceed == true) {
      await _updateStatus('Shipped');
    }
  }

  Future<void> _handleDeliverButtonPressed(Map<String, dynamic> o, {required bool isRejectReturn}) async {
    if (isRejectReturn) {
      final noteCtrl = TextEditingController();
      var shareNote = false;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            title: const Text('Reject Return Request?', style: TextStyle(fontWeight: FontWeight.w800)),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('This will close the return request and keep the order status as Delivered.', style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Rejection Reason / Note (Optional)',
                      hintText: 'e.g. Return window expired / Product inspected',
                    ),
                  ),
                  const SizedBox(height: 6),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: shareNote,
                    onChanged: (v) => setModalState(() => shareNote = v ?? false),
                    title: const Text('Share reason with customer on tracking timeline', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reject Return & Keep Delivered')),
            ],
          ),
        ),
      );
      final reason = noteCtrl.text.trim();
      noteCtrl.dispose();
      if (confirmed == true) {
        await _updateStatus('Delivered', note: reason.isEmpty ? 'Return request rejected' : reason, shareNoteWithCustomer: shareNote);
      }
      return;
    }

    final isCodPending = (o['paymentMethod'] ?? '').toString().toLowerCase() == 'cod' &&
        (o['paymentStatus'] ?? '').toString().toLowerCase() == 'pending';
    if (isCodPending) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('COD Payment Still Pending', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Text(
            'This is a Cash on Delivery order of ${AppConfig.formatInr(o['totalAmount'] as num? ?? 0)} and payment is still Pending.\n\nRemember to click "Mark Paid (COD)" once cash is settled.',
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Mark Delivered'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await _updateStatus('Delivered');
  }

  Future<void> _confirmAndCancel() async {
    final reasonCtrl = TextEditingController();
    var shareWithCustomer = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Cancel Order?', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 420,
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
                const SizedBox(height: 6),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: shareWithCustomer,
                  onChanged: (v) => setModalState(() => shareWithCustomer = v ?? false),
                  title: const Text('Show this reason to customer (unchecked = internal admin note only)', style: TextStyle(fontSize: 12)),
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
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed == true) {
      await _updateStatus('Cancelled', note: reason, shareNoteWithCustomer: shareWithCustomer);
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
    var restockItems = (o['orderStatus'] ?? '').toString().toLowerCase() == 'return requested';
    var shareReason = false;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Record Order Refund', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 440,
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
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: restockItems,
                  onChanged: (v) => setModalState(() => restockItems = v ?? false),
                  title: const Text('Restock returned items back to inventory (idempotent)', style: TextStyle(fontSize: 12)),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: shareReason,
                  onChanged: (v) => setModalState(() => shareReason = v ?? false),
                  title: const Text('Show refund reason to customer (unchecked = internal note only)', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Record Refund')),
          ],
        ),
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
          'restockItems': restockItems,
          'shareReasonWithCustomer': shareReason,
        },
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        final updated = Map<String, dynamic>.from(json['data'] as Map);
        setState(() {
          _order = updated;
          _syncShipmentControllers(updated);
        });
        showAppToast(context, 'Refund of ${AppConfig.formatInr(amt)} recorded');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _markCodPaid(Map<String, dynamic> o) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm COD Collection?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          'Mark Cash on Delivery payment of ${AppConfig.formatInr(o['totalAmount'] as num? ?? 0)} as Paid?',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm Paid')),
        ],
      ),
    );
    if (confirmed != true) return;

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
    final finalCarrier = carrier.isEmpty ? 'Courier' : carrier;
    var urlText = _trackingUrlCtrl.text.trim().isNotEmpty
        ? _trackingUrlCtrl.text.trim()
        : _autoTrackingUrl(finalCarrier, tracking);
    if (urlText.isNotEmpty && !(urlText.startsWith('http://') || urlText.startsWith('https://'))) {
      showAppToast(context, 'Tracking URL must start with http:// or https://.', isError: true);
      return;
    }

    setState(() => _acting = true);
    try {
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

  Future<void> _fetchDelhiveryWaybill() async {
    setState(() => _fetchingWaybill = true);
    try {
      final res = await ApiClient.instance.dio.post(
        '/admin/orders/${widget.orderId}/fetch-waybill',
        data: const {'force': false},
      );
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      final waybill = (data['waybill'] ?? '').toString().trim();
      final carrier = (data['carrier'] ?? 'Delhivery').toString().trim();
      final trackUrl = (data['trackingUrl'] ?? '').toString().trim();
      final alreadyExists = data['alreadyExists'] == true;
      if (waybill.isNotEmpty && mounted) {
        setState(() {
          _carrierCtrl.text = carrier.isEmpty ? 'Delhivery' : carrier;
          _trackingCtrl.text = waybill;
          if (trackUrl.isNotEmpty) {
            _trackingUrlCtrl.text = trackUrl;
            _trackingUrlEdited = true;
          } else {
            _trackingUrlEdited = false;
            _maybeRefreshAutoUrl();
          }
        });
        showAppToast(
          context,
          alreadyExists
              ? 'Existing AWB $waybill loaded.'
              : 'Delhivery WayBill $waybill fetched — click Save Shipment to dispatch.',
        );
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _fetchingWaybill = false);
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
          subtitle: o != null ? 'Placed on ${AppConfig.formatDateTime(o['createdAt']?.toString())}' : 'Order details & fulfillment',
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go('/orders'),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('All Orders'),
            ),
            if (o != null) ...[
              OutlinedButton.icon(
                onPressed: () => _copyText((o['id'] ?? widget.orderId).toString(), 'Order ID'),
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: const Text('Copy ID'),
              ),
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
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isNotFound ? Icons.search_off_rounded : Icons.error_outline_rounded,
                              size: 44,
                              color: _isNotFound ? context.colors.textMuted : AppColors.danger,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _isNotFound ? 'Order #${widget.orderId} not found' : 'Failed to load order details',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                            if (_loadError != null && !_isNotFound) ...[
                              const SizedBox(height: 6),
                              Text(_loadError!, textAlign: TextAlign.center, style: TextStyle(color: context.colors.textMuted)),
                            ],
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 10,
                              children: [
                                OutlinedButton(onPressed: () => context.go('/orders'), child: const Text('Back to Orders')),
                                if (!_isNotFound)
                                  ElevatedButton.icon(
                                    onPressed: _load,
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Retry'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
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
    final canDeliver = norm == 'shipped' || norm == 'out for delivery';
    final canRejectReturn = norm == 'return requested';
    final canCancel = !['delivered', 'cancelled', 'refunded', 'return requested'].contains(norm);
    final canMarkCodPaid = (o['paymentMethod'] ?? '').toString().toLowerCase() == 'cod' &&
        payStatus.toLowerCase() == 'pending' &&
        !['cancelled', 'refunded'].contains(norm);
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
                    onPressed: _acting ? null : () => _handleShipButtonPressed(o),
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
                    onPressed: _acting ? null : () => _handleDeliverButtonPressed(o, isRejectReturn: false),
                    icon: const Icon(Icons.done_all_rounded, size: 16),
                    label: const Text('Mark Delivered'),
                  ),
                if (canRejectReturn)
                  OutlinedButton.icon(
                    onPressed: _acting ? null : () => _handleDeliverButtonPressed(o, isRejectReturn: true),
                    icon: const Icon(Icons.assignment_return_outlined, size: 16),
                    label: const Text('Reject Return (Keep Delivered)'),
                  ),
                if (canMarkCodPaid)
                  ElevatedButton(
                    onPressed: _acting ? null : () => _markCodPaid(o),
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
    final codFee = (o['codFee'] as num?)?.toDouble() ?? 0.0;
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
              final rawColor = (it['selectedColor'] ?? '').toString().trim();
              final metaParts = [
                'Size: ${it['selectedSize']}',
                if (rawColor.isNotEmpty && rawColor != 'Default') 'Color: $rawColor',
                'Qty: ${it['quantity']} × ${AppConfig.formatInr(it['price'] as num? ?? 0)}',
              ];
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
                            metaParts.join(' • '),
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
                Text('Taxable Value (Excl. 5% GST)', style: TextStyle(fontSize: 12, color: c.textMuted)),
                Text(AppConfig.formatInr((o['taxableValue'] as num?) ?? (subtotal / 1.05)), style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CGST + SGST (5% Incl.)', style: TextStyle(fontSize: 12, color: c.textMuted)),
                Text(AppConfig.formatInr((o['gstAmount'] as num?) ?? (subtotal - (subtotal / 1.05))), style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Items Subtotal (Incl. Tax)', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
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
            if (codFee > 0) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('COD Handling Fee', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  Text(AppConfig.formatInr(codFee), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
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
    final normCurr = currStatus.trim().toLowerCase();
    final isTerminal = ['cancelled', 'refunded', 'return requested'].contains(normCurr);

    var currIdx = normCurr == 'pending'
        ? 0
        : _milestoneSteps.indexWhere((s) => s.toLowerCase() == normCurr);
    if (isTerminal) {
      var reachedIdx = 0;
      for (final raw in timeline) {
        if (raw is Map) {
          final st = (raw['status'] ?? '').toString().trim().toLowerCase();
          final idx = st == 'pending' ? 0 : _milestoneSteps.indexWhere((s) => s.toLowerCase() == st);
          if (idx > reachedIdx) reachedIdx = idx;
        }
      }
      if (normCurr == 'return requested' && timeline.isEmpty) {
        reachedIdx = _milestoneSteps.length - 1;
      }
      currIdx = reachedIdx;
    }

    final terminalColor = normCurr == 'refunded'
        ? const Color(0xFF9333EA)
        : (normCurr == 'return requested' ? AppColors.warning : AppColors.danger);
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
                const Text('Order Progress & Audit Timeline', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text(
                  'Same milestones as Storefront',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ...List.generate(_milestoneSteps.length, (i) {
                    final label = _milestoneSteps[i];
                    final done = currIdx >= 0 && i <= currIdx;
                    final isLastMain = i == _milestoneSteps.length - 1;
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
                        if (!isLastMain || isTerminal)
                          Container(
                            width: 18,
                            height: 2,
                            color: (isLastMain && isTerminal)
                                ? terminalColor
                                : ((currIdx > i) ? c.primary : c.border),
                          ),
                      ],
                    );
                  }),
                  if (isTerminal)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: terminalColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: terminalColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            normCurr == 'cancelled' ? Icons.cancel : Icons.assignment_return,
                            size: 14,
                            color: terminalColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            currStatus,
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: terminalColor),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 24),
            ...timeline.reversed.map((raw) {
              final ev = raw as Map;
              final st = (ev['status'] ?? '').toString();
              final isInternal = ev['isInternal'] == true;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      height: 8,
                      width: 8,
                      decoration: BoxDecoration(color: isInternal ? c.textMuted : c.primary, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (st.isNotEmpty) StatusBadge(status: st),
                              Text((ev['message'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isInternal ? c.surfaceSubtle : c.primarySoft,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isInternal ? 'INTERNAL AUDIT' : 'CUSTOMER VISIBLE',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: isInternal ? c.textMuted : c.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${(ev['actor'] ?? 'System').toString().toUpperCase()} • ${AppConfig.formatDateTime(ev['createdAt']?.toString())}',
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
    final pay = (o['payment'] as Map?) ?? {};
    final fullAddressStr =
        '${addr['fullName'] ?? ''}\n${addr['address_line1'] ?? ''} ${addr['address_line2'] ?? ''}\n${addr['city'] ?? ''}, ${addr['state'] ?? ''} - ${addr['pincode'] ?? ''}\nPhone: ${addr['phone'] ?? ''}';
    final rzpPayId = (pay['razorpayPaymentId'] ?? '').toString().trim();
    final rzpOrdId = (pay['razorpayOrderId'] ?? '').toString().trim();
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
                const Text('Customer & Shipping', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                TextButton.icon(
                  onPressed: () => _copyText(fullAddressStr, 'Shipping address'),
                  icon: const Icon(Icons.copy_rounded, size: 13),
                  label: const Text('Copy Addr', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text((cust['name'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
            Row(
              children: [
                Expanded(child: Text((cust['email'] ?? '').toString(), style: TextStyle(fontSize: 12, color: c.textMuted))),
                if ((cust['email'] ?? '').toString().isNotEmpty && cust['email'] != 'N/A')
                  IconButton(
                    icon: Icon(Icons.copy_rounded, size: 13, color: c.textMuted),
                    onPressed: () => _copyText((cust['email'] ?? '').toString(), 'Email'),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy Email',
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text((cust['phone'] ?? '').toString(), style: TextStyle(fontSize: 12, color: c.textMuted))),
                if ((cust['phone'] ?? '').toString().isNotEmpty && cust['phone'] != 'N/A')
                  IconButton(
                    icon: Icon(Icons.copy_rounded, size: 13, color: c.textMuted),
                    onPressed: () => _copyText((cust['phone'] ?? '').toString(), 'Phone'),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy Phone',
                  ),
              ],
            ),
            const Divider(height: 20),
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
            if (rzpPayId.isNotEmpty || rzpOrdId.isNotEmpty) ...[
              const Divider(height: 20),
              Text('GATEWAY TRANSACTION', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.textMuted)),
              const SizedBox(height: 4),
              if (rzpPayId.isNotEmpty)
                Text('Razorpay Payment: $rzpPayId', style: TextStyle(fontSize: 11.5, fontFamily: 'monospace', color: c.textSecondary)),
              if (rzpOrdId.isNotEmpty)
                Text('Razorpay Order: $rzpOrdId', style: TextStyle(fontSize: 11, fontFamily: 'monospace', color: c.textMuted)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShipmentCard(Map<String, dynamic> o) {
    final ship = (o['shipment'] as Map?) ?? {};
    final normStatus = (o['orderStatus'] ?? '').toString().trim().toLowerCase();
    final isLocked = ['cancelled', 'refunded', 'return requested'].contains(normStatus);
    final hasTracking = (ship['trackingNumber'] ?? '').toString().trim().isNotEmpty;
    final shipBadgeStatus = normStatus == 'delivered'
        ? 'Delivered'
        : (normStatus == 'out for delivery' ? 'Out for Delivery' : 'Shipped');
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
                if (hasTracking) StatusBadge(status: shipBadgeStatus),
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
                    Row(
                      children: [
                        Expanded(child: Text('AWB: ${ship['trackingNumber']}', style: TextStyle(fontSize: 12.5, color: c.primary))),
                        IconButton(
                          icon: Icon(Icons.copy_rounded, size: 13, color: c.textMuted),
                          onPressed: () => _copyText((ship['trackingNumber'] ?? '').toString(), 'AWB Number'),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Copy AWB',
                        ),
                      ],
                    ),
                    if ((ship['estimatedDelivery'] ?? '').toString().isNotEmpty)
                      Text('ETA: ${ship['estimatedDelivery']}', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _carrierCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(labelText: 'Courier / Carrier *'),
              onChanged: (_) => _maybeRefreshAutoUrl(),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _trackingCtrl,
                    enabled: !isLocked,
                    decoration: const InputDecoration(labelText: 'Tracking / AWB Number *'),
                    onChanged: (_) => _maybeRefreshAutoUrl(),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: (_acting || _fetchingWaybill || isLocked) ? null : _fetchDelhiveryWaybill,
                    icon: _fetchingWaybill
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.qr_code_2_rounded, size: 16),
                    label: Text(_fetchingWaybill ? 'Fetching...' : 'Fetch WayBill'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _trackingUrlCtrl,
              enabled: !isLocked,
              decoration: InputDecoration(
                labelText: 'Courier Tracking URL (Visible to Customer)',
                hintText: 'https://...',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  tooltip: 'Test Tracking URL in Browser',
                  onPressed: () {
                    final u = _trackingUrlCtrl.text.trim();
                    if (u.startsWith('http://') || u.startsWith('https://')) {
                      openUrlInBrowser(u);
                    } else {
                      showAppToast(context, 'Enter a valid http:// or https:// tracking URL first.', isError: true);
                    }
                  },
                ),
              ),
              onChanged: (_) => _trackingUrlEdited = true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _estDeliveryCtrl,
              enabled: !isLocked,
              decoration: InputDecoration(
                labelText: 'Estimated Delivery (Optional)',
                hintText: 'YYYY-MM-DD',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                  tooltip: 'Pick ETA Date',
                  onPressed: isLocked ? null : _pickEstimatedDeliveryDate,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dispatchNoteCtrl,
              enabled: !isLocked,
              decoration: const InputDecoration(
                labelText: 'Internal Dispatch Note (Admin Only — Hidden from Customer)',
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Internal Notes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: c.surfaceSubtle, borderRadius: BorderRadius.circular(6)),
                  child: Text('Admin Only • Private', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.textMuted)),
                ),
              ],
            ),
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
                        '${n['author'] ?? 'Admin'} • ${AppConfig.formatDateTime(n['createdAt']?.toString())}',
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
