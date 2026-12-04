import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/status_badge.dart';

class DeliverySettingsScreen extends StatefulWidget {
  const DeliverySettingsScreen({super.key});

  @override
  State<DeliverySettingsScreen> createState() => _DeliverySettingsScreenState();
}

class _DeliverySettingsScreenState extends State<DeliverySettingsScreen> {
  int _activeTab = 0;
  bool _loading = true;
  bool _saving = false;
  bool _syncingProducts = false;
  String? _loadError;

  Map<String, dynamic> _settings = {};
  List<Map<String, dynamic>> _zones = [];

  // Global form controllers
  String _mode = 'pan_india';
  bool _skipSundays = false;
  bool _codEnabled = true;
  final _codFeeCtrl = TextEditingController();
  final _unservMsgCtrl = TextEditingController();

  // Live simulator
  final _simPinCtrl = TextEditingController();
  final _simCityCtrl = TextEditingController();
  final _simStateCtrl = TextEditingController();
  final _simSubtotalCtrl = TextEditingController(text: '999');
  Map<String, dynamic>? _simResult;
  bool _simLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codFeeCtrl.dispose();
    _unservMsgCtrl.dispose();
    _simPinCtrl.dispose();
    _simCityCtrl.dispose();
    _simStateCtrl.dispose();
    _simSubtotalCtrl.dispose();
    super.dispose();
  }

  void _syncSettingsControllers(Map<String, dynamic> s) {
    _mode = (s['serviceabilityMode'] ?? 'pan_india').toString();
    _skipSundays = s['skipSundays'] == true;
    _codEnabled = s['codEnabled'] != false;
    _codFeeCtrl.text = (s['codFee'] ?? 0).toString();
    _unservMsgCtrl.text = (s['unserviceableMessage'] ?? '').toString();
  }

  Future<void> _refreshSimulatorIfNeeded() async {
    if (_simResult == null) return;
    if (_simPinCtrl.text.trim().isNotEmpty ||
        _simCityCtrl.text.trim().isNotEmpty ||
        _simStateCtrl.text.trim().isNotEmpty) {
      await _runSimulator();
    } else if (mounted) {
      setState(() => _simResult = null);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final res = await ApiClient.instance.dio.get('/admin/delivery/settings');
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      final s = Map<String, dynamic>.from((data['settings'] as Map?) ?? {});
      final z = ((data['zones'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) {
        setState(() {
          _settings = s;
          _zones = z;
          _syncSettingsControllers(s);
        });
      }
    } catch (e) {
      final msg = ApiClient.readableError(e);
      if (mounted) {
        setState(() => _loadError = msg);
        showAppToast(context, msg, isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _saveSettings({String? overrideMode}) async {
    setState(() => _saving = true);
    try {
      final res = await ApiClient.instance.dio.put('/admin/delivery/settings', data: {
        'serviceabilityMode': overrideMode ?? _mode,
        'skipSundays': _skipSundays,
        'freeDeliveryMinOrder': 0.0,
        'freeDeliveryMinQty': 0,
        'codEnabled': _codEnabled,
        'codMaxAmount': 0.0,
        'codFee': double.tryParse(_codFeeCtrl.text.trim()) ?? 0.0,
        'respectProductFreeShipping': false,
        'unserviceableMessage': _unservMsgCtrl.text.trim(),
      });
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      final s = Map<String, dynamic>.from((data['settings'] as Map?) ?? {});
      if (mounted) {
        setState(() {
          _settings = s;
          _syncSettingsControllers(s);
        });
        showAppToast(context, 'Delivery settings saved & storefront synced');
      }
      await _refreshSimulatorIfNeeded();
      return true;
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _syncAllProductsToStandard() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Products to Standard Shipping?'),
        content: const Text(
          'This will change every product currently set to "Free Shipping" to "Standard" and clean stale "Free Delivery" service badges so global rules & zone overrides apply uniformly.',
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset Products')),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _syncingProducts = true);
    try {
      final res = await ApiClient.instance.dio.post('/admin/delivery/sync-products-standard', data: {
        'cleanServiceBadges': true,
      });
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      final updatedCount = data['updatedShippingCount'] ?? 0;
      final badgeCount = data['cleanedBadgesCount'] ?? 0;
      if (mounted) {
        showAppToast(
          context,
          'Updated $updatedCount product shipping rule(s) & cleaned $badgeCount badge set(s).',
        );
      }
      await _refreshSimulatorIfNeeded();
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _syncingProducts = false);
    }
  }

  Future<void> _runSimulator() async {
    setState(() => _simLoading = true);
    try {
      final res = await ApiClient.instance.dio.post('/admin/delivery/test', data: {
        'pincode': _simPinCtrl.text.trim(),
        'city': _simCityCtrl.text.trim(),
        'state': _simStateCtrl.text.trim(),
        'subtotal': double.tryParse(_simSubtotalCtrl.text.trim()) ?? 999.0,
        'totalQty': 1,
      });
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _simResult = Map<String, dynamic>.from((json['data'] as Map?) ?? {}));
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _simLoading = false);
    }
  }

  Future<void> _openZoneDialog({Map<String, dynamic>? existing}) async {
    final nameCtrl = TextEditingController(text: (existing?['zoneName'] ?? '').toString());
    var matchType = (existing?['matchType'] ?? 'city_state').toString();
    final stateCtrl = TextEditingController(text: (existing?['state'] ?? '').toString());
    final cityCtrl = TextEditingController(text: (existing?['city'] ?? '').toString());
    final pinsCtrl = TextEditingController(text: (existing?['pincodes'] ?? '').toString());
    var isServiceable = existing?['isServiceable'] != false;
    final minDaysCtrl = TextEditingController(text: (existing?['minDays'] ?? 2).toString());
    final maxDaysCtrl = TextEditingController(text: (existing?['maxDays'] ?? 4).toString());
    final feeCtrl = TextEditingController(
      text: existing?['shippingFeeOverride'] != null ? existing!['shippingFeeOverride'].toString() : '',
    );
    final freeQtyCtrl = TextEditingController(
      text: existing?['freeDeliveryMinQty'] != null ? existing!['freeDeliveryMinQty'].toString() : '',
    );
    var codAvail = existing?['codAvailable'] != false;
    var isActive = existing?['isActive'] != false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(
            existing == null ? 'Add Delivery Location / Zone' : 'Edit Delivery Zone',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Zone Name *',
                      hintText: 'e.g. Jodhpur Hub, Delhi NCR Metro, Blocked Jaipur',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('zone-match-$matchType-${existing?['id'] ?? 'new'}'),
                    initialValue: matchType,
                    decoration: const InputDecoration(labelText: 'Location Match Rule'),
                    items: const [
                      DropdownMenuItem(value: 'pincode_exact', child: Text('Exact Pincodes (e.g. 342001, 342003)')),
                      DropdownMenuItem(value: 'pincode_prefix', child: Text('Pincode Prefix (e.g. 342, 110, 400)')),
                      DropdownMenuItem(value: 'city_state', child: Text('City + State (e.g. Jodhpur, Udaipur)')),
                      DropdownMenuItem(value: 'state', child: Text('Full State (e.g. Rajasthan, Delhi)')),
                    ],
                    onChanged: (v) => setDlg(() => matchType = v ?? 'city_state'),
                  ),
                  const SizedBox(height: 12),
                  if (matchType == 'pincode_exact' || matchType == 'pincode_prefix')
                    TextField(
                      controller: pinsCtrl,
                      decoration: InputDecoration(
                        labelText: matchType == 'pincode_exact'
                            ? '6-Digit Pincodes (comma separated) *'
                            : 'Pincode Prefixes (comma separated) *',
                        hintText: matchType == 'pincode_exact' ? '342001, 342003, 110001' : '342, 110, 400',
                      ),
                    ),
                  if (matchType == 'city_state' || matchType == 'state') ...[
                    TextField(
                      controller: stateCtrl,
                      decoration: InputDecoration(
                        labelText: matchType == 'state' ? 'State(s) (comma separated) *' : 'State (Optional filter)',
                        hintText: 'Rajasthan',
                      ),
                    ),
                    if (matchType == 'city_state') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: cityCtrl,
                        decoration: const InputDecoration(
                          labelText: 'City Names (comma separated) *',
                          hintText: 'Jodhpur, Udaipur, Kota',
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isServiceable,
                    onChanged: (v) => setDlg(() => isServiceable = v),
                    title: Text(
                      isServiceable ? 'Serviceable (Deliver Orders Here)' : 'Blocked (Do Not Deliver Here)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isServiceable ? AppColors.success : AppColors.danger,
                      ),
                    ),
                  ),
                  if (isServiceable) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minDaysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Min Transit Days *'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: maxDaysCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Max Transit Days *'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: feeCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Shipping Fee Override (₹)',
                              hintText: 'Leave empty for global',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: freeQtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Free Delivery Min Qty (e.g. 2)',
                              hintText: 'Optional (0 or empty = off)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: codAvail,
                      onChanged: (v) => setDlg(() => codAvail = v),
                      title: const Text('COD Available in this Zone', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: isActive,
                    onChanged: (v) => setDlg(() => isActive = v),
                    title: const Text('Active', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Zone')),
          ],
        ),
      ),
    );

    final payload = {
      'zoneName': nameCtrl.text.trim(),
      'matchType': matchType,
      'state': stateCtrl.text.trim(),
      'city': cityCtrl.text.trim(),
      'pincodes': pinsCtrl.text.trim(),
      'isServiceable': isServiceable,
      'minDays': int.tryParse(minDaysCtrl.text.trim()) ?? 2,
      'maxDays': int.tryParse(maxDaysCtrl.text.trim()) ?? 4,
      'shippingFeeOverride': feeCtrl.text.trim().isEmpty ? null : double.tryParse(feeCtrl.text.trim()),
      'freeDeliveryAbove': null,
      'freeDeliveryMinQty': freeQtyCtrl.text.trim().isEmpty ? null : int.tryParse(freeQtyCtrl.text.trim()),
      'codAvailable': codAvail,
      'expressAvailable': existing?['expressAvailable'] ?? true,
      'priority': existing?['priority'] ?? 100,
      'isActive': isActive,
    };

    nameCtrl.dispose();
    stateCtrl.dispose();
    cityCtrl.dispose();
    pinsCtrl.dispose();
    minDaysCtrl.dispose();
    maxDaysCtrl.dispose();
    feeCtrl.dispose();
    freeQtyCtrl.dispose();

    if (saved != true) return;
    setState(() => _saving = true);
    try {
      if (existing == null) {
        await ApiClient.instance.dio.post('/admin/delivery/zones', data: payload);
        if (mounted) showAppToast(context, 'Delivery zone created');
      } else {
        await ApiClient.instance.dio.patch('/admin/delivery/zones/${existing['id']}', data: payload);
        if (mounted) showAppToast(context, 'Delivery zone updated');
      }
      await _load();
      await _refreshSimulatorIfNeeded();
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteZone(Map<String, dynamic> z) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Delivery Zone?'),
        content: Text('Delete "${z['zoneName']}"? This immediately updates storefront checkout serviceability.'),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _saving = true);
    try {
      await ApiClient.instance.dio.delete('/admin/delivery/zones/${z['id']}');
      if (mounted) showAppToast(context, 'Zone deleted');
      await _load();
      await _refreshSimulatorIfNeeded();
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleZoneActive(Map<String, dynamic> z, bool val) async {
    try {
      await ApiClient.instance.dio.patch('/admin/delivery/zones/${z['id']}', data: {'isActive': val});
      await _load();
      await _refreshSimulatorIfNeeded();
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final activeZonesCount = _zones.where((z) => z['isActive'] == true && z['isServiceable'] == true).length;

    return Column(
      children: [
        AdminPageHeader(
          title: 'Delivery & Shipping Zones',
          subtitle: 'Configure location serviceability, cutoff times, delivery dates & COD rules.',
          actions: [
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
            ElevatedButton.icon(
              onPressed: _saving ? null : () => _openZoneDialog(),
              icon: const Icon(Icons.add_location_alt_outlined, size: 16),
              label: const Text('Add Zone / Pincode'),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _loadError != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
                          const SizedBox(height: 10),
                          Text(_loadError!),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _load, child: const Text('Retry')),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        // Mode quick banner
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Wrap(
                              spacing: 16,
                              runSpacing: 12,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _mode == 'whitelist' ? Icons.verified_user : Icons.public,
                                          size: 20,
                                          color: _mode == 'whitelist' ? AppColors.warning : AppColors.success,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _mode == 'whitelist'
                                              ? 'STRICT LOCATION WHITELIST MODE (Only $activeZonesCount Active Zones Served)'
                                              : 'PAN-INDIA MODE (Delivers Everywhere Except Blocked Zones)',
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _mode == 'whitelist'
                                          ? 'Unlisted cities/pincodes (e.g. Jaipur if not in table) will receive an instant warning & order is blocked.'
                                          : 'All Indian pincodes allowed using default ETA (${_settings['defaultMinDays'] ?? 3}–${_settings['defaultMaxDays'] ?? 5} days), unless explicitly blocked below.',
                                      style: TextStyle(fontSize: 12, color: c.textMuted),
                                    ),
                                  ],
                                ),
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(value: 'pan_india', label: Text('Pan-India')),
                                    ButtonSegment(value: 'whitelist', label: Text('Strict Zones Only')),
                                  ],
                                  selected: {_mode},
                                  onSelectionChanged: (s) async {
                                    final prev = _mode;
                                    final next = s.first;
                                    setState(() => _mode = next);
                                    final ok = await _saveSettings(overrideMode: next);
                                    if (!ok && mounted) {
                                      setState(() => _mode = prev);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Live Pincode / City Tester
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Live Location Serviceability & ETA Simulator',
                                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text('Test any pincode/city (like Jaipur 302001 or Delhi 110001) to preview customer Checkout warning & ETA.',
                                    style: TextStyle(fontSize: 12, color: c.textMuted)),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 150,
                                      child: TextField(
                                        controller: _simPinCtrl,
                                        decoration: const InputDecoration(labelText: 'Pincode', hintText: '302001'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 160,
                                      child: TextField(
                                        controller: _simCityCtrl,
                                        decoration: const InputDecoration(labelText: 'City', hintText: 'Jaipur'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 160,
                                      child: TextField(
                                        controller: _simStateCtrl,
                                        decoration: const InputDecoration(labelText: 'State', hintText: 'Rajasthan'),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 130,
                                      child: TextField(
                                        controller: _simSubtotalCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(labelText: 'Subtotal (₹)'),
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: _simLoading ? null : _runSimulator,
                                      icon: const Icon(Icons.radar_rounded, size: 16),
                                      label: Text(_simLoading ? 'Checking...' : 'Test Location'),
                                    ),
                                  ],
                                ),
                                if (_simResult != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: _simResult!['serviceable'] == true
                                          ? AppColors.success.withValues(alpha: 0.08)
                                          : AppColors.danger.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: _simResult!['serviceable'] == true ? AppColors.success : AppColors.danger,
                                      ),
                                    ),
                                    child: Text(
                                      _simResult!['serviceable'] == true
                                          ? 'SERVICEABLE (${_simResult!['zoneName']}) • ETA: ${_simResult!['estimatedDeliveryRange']} (${_simResult!['estimatedDelivery']}) • Shipping: ${AppConfig.formatInr(_simResult!['shippingFee'] as num? ?? 0)} • COD: ${_simResult!['codAvailable'] == true ? (((_simResult!['codFee'] as num?)?.toDouble() ?? 0) > 0 ? 'Allowed (+${AppConfig.formatInr(_simResult!['codFee'] as num)} fee)' : 'Allowed (Free)') : 'Blocked (${_simResult!['codUnavailableReason']})'}'
                                          : 'BLOCKED (${_simResult!['zoneName']}) • ${_simResult!['message']}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _simResult!['serviceable'] == true ? AppColors.success : AppColors.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Align(
                          alignment: Alignment.centerLeft,
                          child: SegmentedButton<int>(
                            segments: [
                              ButtonSegment(
                                value: 0,
                                icon: const Icon(Icons.location_on_outlined, size: 16),
                                label: Text('Delivery Zones & Pincodes (${_zones.length})'),
                              ),
                              const ButtonSegment(
                                value: 1,
                                icon: Icon(Icons.tune_rounded, size: 16),
                                label: Text('Global Shipping, Cutoff & COD Settings'),
                              ),
                            ],
                            selected: {_activeTab},
                            onSelectionChanged: (s) => setState(() => _activeTab = s.first),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_activeTab == 0)
                          // Tab 1: Zones Table
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: _zones.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.map_outlined, size: 42, color: c.textMuted),
                                        const SizedBox(height: 10),
                                        const Text('No custom location zones configured yet.', style: TextStyle(fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 6),
                                        Text('Add cities or pincodes (e.g. Jodhpur 342xxx, Delhi 110xxx) with SLA days.',
                                            style: TextStyle(fontSize: 12, color: c.textMuted)),
                                        const SizedBox(height: 14),
                                        ElevatedButton.icon(
                                          onPressed: () => _openZoneDialog(),
                                          icon: const Icon(Icons.add, size: 16),
                                          label: const Text('Add First Zone'),
                                        ),
                                      ],
                                    ),
                                  )
                                : LayoutBuilder(
                                    builder: (context, tc) {
                                      final minW = tc.maxWidth > 940 ? tc.maxWidth : 940.0;
                                      return HorizontalScrollBox(
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(minWidth: minW),
                                          child: DataTable(
                                            headingRowColor: WidgetStateProperty.all(c.surfaceSubtle),
                                            columns: const [
                                              DataColumn(label: Text('ZONE NAME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('RULE / TARGET', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('SLA (DAYS)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('FEE / COD', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('ACTIVE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                              DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                                            ],
                                            rows: _zones.map((z) {
                                              final targetText = [
                                                if ((z['pincodes'] ?? '').toString().isNotEmpty) 'Pin: ${z['pincodes']}',
                                                if ((z['city'] ?? '').toString().isNotEmpty) 'City: ${z['city']}',
                                                if ((z['state'] ?? '').toString().isNotEmpty) 'State: ${z['state']}',
                                              ].join(' • ');
                                              final serv = z['isServiceable'] == true;
                                              return DataRow(cells: [
                                                DataCell(Text((z['zoneName'] ?? '').toString(), style: const TextStyle(fontWeight: FontWeight.w700))),
                                                DataCell(SizedBox(
                                                  width: 220,
                                                  child: Text('${z['matchType']} — $targetText',
                                                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                                )),
                                                DataCell(StatusBadge(status: serv ? 'Active' : 'Blocked')),
                                                DataCell(Text(serv ? '${z['minDays']}–${z['maxDays']} days' : 'Blocked',
                                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
                                                DataCell(Text(
                                                  '${z['shippingFeeOverride'] != null ? AppConfig.formatInr(z['shippingFeeOverride'] as num) : 'Global'}${((z['freeDeliveryMinQty'] as num?)?.toInt() ?? 0) > 0 ? ' • Free ≥${z['freeDeliveryMinQty']} qty' : ''} • ${z['codAvailable'] == true ? 'COD ✓' : 'No COD'}',
                                                  style: const TextStyle(fontSize: 12),
                                                )),
                                                DataCell(Switch(
                                                  value: z['isActive'] == true,
                                                  onChanged: (v) => _toggleZoneActive(z, v),
                                                )),
                                                DataCell(Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      icon: const Icon(Icons.edit_outlined, size: 17),
                                                      onPressed: () => _openZoneDialog(existing: z),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.danger),
                                                      onPressed: () => _deleteZone(z),
                                                    ),
                                                  ],
                                                )),
                                              ]);
                                            }).toList(),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          )
                        else
                          // Tab 2: Global Rules
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Delivery Date Schedule', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    value: _skipSundays,
                                    onChanged: (v) => setState(() => _skipSundays = v),
                                    title: const Text('Skip Sundays when estimating delivery date', style: TextStyle(fontSize: 13)),
                                  ),
                                  const Divider(height: 24),
                                  const Text('Cash on Delivery (COD) Controls & Warning Text', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    value: _codEnabled,
                                    onChanged: (v) => setState(() => _codEnabled = v),
                                    title: const Text('Enable Cash on Delivery Globally', style: TextStyle(fontSize: 13)),
                                  ),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: [
                                      SizedBox(width: 190, child: TextField(controller: _codFeeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'COD Fee (₹, 0=Free)'))),
                                      SizedBox(width: 480, child: TextField(controller: _unservMsgCtrl, decoration: const InputDecoration(labelText: 'Unserviceable Location Warning Message'))),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 10,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: _saving ? null : () => _saveSettings(),
                                        icon: const Icon(Icons.save_outlined, size: 17),
                                        label: Text(_saving ? 'Saving...' : 'Save Global Delivery Rules'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: (_saving || _syncingProducts) ? null : _syncAllProductsToStandard,
                                        icon: const Icon(Icons.sync_rounded, size: 17),
                                        label: Text(_syncingProducts ? 'Syncing Products...' : 'Set All Products to Standard Shipping'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ],
    );
  }
}
