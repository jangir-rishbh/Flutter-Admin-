import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';

class DeliverySettingsScreen extends StatefulWidget {
  const DeliverySettingsScreen({super.key});

  @override
  State<DeliverySettingsScreen> createState() => _DeliverySettingsScreenState();
}

class _DeliverySettingsScreenState extends State<DeliverySettingsScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  Map<String, dynamic> _delhivery = {};
  String _dateMode = 'delhivery_tat';
  String _mot = 'S';
  bool _skipSundays = false;
  final _warehousePinCtrl = TextEditingController(text: '333033');
  final _handlingDaysCtrl = TextEditingController(text: '1');
  final _deliveryDaysCtrl = TextEditingController(text: '7');
  final _codFeeCtrl = TextEditingController();
  final _unservMsgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _warehousePinCtrl.dispose();
    _handlingDaysCtrl.dispose();
    _deliveryDaysCtrl.dispose();
    _codFeeCtrl.dispose();
    _unservMsgCtrl.dispose();
    super.dispose();
  }

  void _syncSettingsControllers(Map<String, dynamic> s) {
    final mode = (s['deliveryDateMode'] ?? 'delhivery_tat').toString().trim().toLowerCase();
    _dateMode = (mode == 'manual_days') ? 'manual_days' : 'delhivery_tat';
    final mot = (s['delhiveryMot'] ?? 'S').toString().trim().toUpperCase();
    _mot = (mot == 'E' || mot == 'N') ? mot : 'S';
    _skipSundays = s['skipSundays'] == true;
    final pin = (s['warehousePincode'] ?? '333033').toString().trim();
    _warehousePinCtrl.text = pin.isNotEmpty ? pin : '333033';
    final handling = int.tryParse((s['dispatchHandlingDays'] ?? '1').toString()) ?? 1;
    _handlingDaysCtrl.text = handling.clamp(0, 15).toString();
    final days = int.tryParse((s['deliveryDays'] ?? '7').toString()) ?? 7;
    _deliveryDaysCtrl.text = (days < 1 ? 7 : days).toString();
    _codFeeCtrl.text = (s['codFee'] ?? 0).toString();
    _unservMsgCtrl.text = (s['unserviceableMessage'] ?? '').toString();
  }

  String _previewDateLabel(int daysToAdd) {
    var curr = DateTime.now();
    curr = DateTime(curr.year, curr.month, curr.day);
    var remaining = daysToAdd < 0 ? 0 : daysToAdd;
    while (remaining > 0) {
      curr = curr.add(const Duration(days: 1));
      if (_skipSundays && curr.weekday == DateTime.sunday) {
        continue;
      }
      remaining -= 1;
    }
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekdays[curr.weekday - 1]}, ${curr.day} ${months[curr.month - 1]} ${curr.year}';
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
      final dlv = Map<String, dynamic>.from((data['delhivery'] as Map?) ?? {});
      if (mounted) {
        setState(() {
          _delhivery = dlv;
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

  Future<void> _saveSettings() async {
    final cleanWhPin = _warehousePinCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (cleanWhPin.length != 6) {
      showAppToast(context, 'Enter a valid 6-digit Warehouse Origin Pincode', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final parsedHandling = (int.tryParse(_handlingDaysCtrl.text.trim()) ?? 1).clamp(0, 15);
      final parsedDays = (int.tryParse(_deliveryDaysCtrl.text.trim()) ?? 7).clamp(1, 60);
      final res = await ApiClient.instance.dio.put('/admin/delivery/settings', data: {
        'warehousePincode': cleanWhPin,
        'deliveryDateMode': _dateMode,
        'delhiveryMot': _mot,
        'dispatchHandlingDays': parsedHandling,
        'deliveryDays': parsedDays,
        'skipSundays': _skipSundays,
        'codFee': double.tryParse(_codFeeCtrl.text.trim()) ?? 0.0,
        'unserviceableMessage': _unservMsgCtrl.text.trim(),
      });
      final json = ApiClient.unwrapMap(res);
      final data = Map<String, dynamic>.from((json['data'] as Map?) ?? {});
      final s = Map<String, dynamic>.from((data['settings'] as Map?) ?? {});
      final dlv = Map<String, dynamic>.from((data['delhivery'] as Map?) ?? {});
      if (mounted) {
        setState(() {
          _delhivery = dlv;
          _syncSettingsControllers(s);
        });
        showAppToast(context, 'Global delivery settings saved');
      }
    } catch (e) {
      if (mounted) showAppToast(context, ApiClient.readableError(e), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tokenReady = _delhivery['tokenConfigured'] == true;
    final envName = (_delhivery['environment'] ?? 'production').toString().toUpperCase();
    final handlingVal = (int.tryParse(_handlingDaysCtrl.text.trim()) ?? 1).clamp(0, 15);
    final manualDaysVal = (int.tryParse(_deliveryDaysCtrl.text.trim()) ?? 7).clamp(1, 60);

    return Column(
      children: [
        AdminPageHeader(
          title: 'Global Delivery Settings',
          subtitle: 'Delhivery B2C pincode serviceability, Expected TAT dates, COD fee & warning rules.',
          actions: [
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
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Wrap(
                              spacing: 16,
                              runSpacing: 10,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      tokenReady ? Icons.local_shipping_outlined : Icons.warning_amber_rounded,
                                      size: 20,
                                      color: tokenReady ? AppColors.success : AppColors.warning,
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Delhivery B2C + Expected TAT API ($envName)',
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tokenReady
                                              ? 'Connected • Serviceability, COD eligibility & live ETA synced from Delhivery (Origin: ${_warehousePinCtrl.text.trim()}).'
                                              : 'Add DELHIVERY_API_TOKEN in backend .env to enable live pincode & TAT checks.',
                                          style: TextStyle(fontSize: 12, color: c.textMuted),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Storefront: FREE Delivery',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Delivery Date Schedule',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Choose whether customers see live Delhivery Expected TAT dates from your warehouse or manual fixed days.',
                                  style: TextStyle(fontSize: 12, color: c.textMuted),
                                ),
                                const SizedBox(height: 12),
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(
                                      value: 'delhivery_tat',
                                      icon: Icon(Icons.auto_graph_rounded, size: 16),
                                      label: Text('Delhivery Live TAT'),
                                    ),
                                    ButtonSegment(
                                      value: 'manual_days',
                                      icon: Icon(Icons.calendar_today_outlined, size: 16),
                                      label: Text('Manual Fixed Days'),
                                    ),
                                  ],
                                  selected: {_dateMode},
                                  onSelectionChanged: (s) => setState(() => _dateMode = s.first),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  spacing: 14,
                                  runSpacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 210,
                                      child: TextField(
                                        controller: _warehousePinCtrl,
                                        keyboardType: TextInputType.number,
                                        maxLength: 6,
                                        onChanged: (_) => setState(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Warehouse Origin Pincode',
                                          hintText: '333033',
                                          counterText: '',
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: DropdownButtonFormField<String>(
                                        key: ValueKey('mot-$_mot'),
                                        initialValue: _mot,
                                        decoration: const InputDecoration(labelText: 'Courier Mode (MOT)'),
                                        items: const [
                                          DropdownMenuItem(value: 'S', child: Text('Surface (S)')),
                                          DropdownMenuItem(value: 'E', child: Text('Express (E)')),
                                          DropdownMenuItem(value: 'N', child: Text('Next Day / NDD (N)')),
                                        ],
                                        onChanged: (v) {
                                          if (v != null) setState(() => _mot = v);
                                        },
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: TextField(
                                        controller: _handlingDaysCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        decoration: const InputDecoration(
                                          labelText: 'Dispatch Handling Days (0–15)',
                                          hintText: '1',
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 220,
                                      child: TextField(
                                        controller: _deliveryDaysCtrl,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          labelText: _dateMode == 'delhivery_tat'
                                              ? 'Fallback Delivery Days'
                                              : 'Manual Delivery Days',
                                          hintText: '7',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: c.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: c.border),
                                  ),
                                  child: Text(
                                    _dateMode == 'delhivery_tat'
                                        ? 'Expected Pickup Sent to Delhivery: ${_previewDateLabel(handlingVal)} (+ Courier TAT by destination pincode; fallback $manualDaysVal days)'
                                        : 'If ordered today: Delivery by ${_previewDateLabel(manualDaysVal)}',
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: _skipSundays,
                                  onChanged: (v) => setState(() => _skipSundays = v),
                                  title: const Text(
                                    'Skip Sundays when counting handling / manual delivery days',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    _skipSundays
                                        ? 'Sundays are skipped while calculating pickup or manual fallback dates.'
                                        : 'All calendar days including Sundays are counted (Delhivery still adjusts delivery holidays/Sundays automatically).',
                                    style: TextStyle(fontSize: 11.5, color: c.textMuted),
                                  ),
                                ),
                                const Divider(height: 24),
                                const Text(
                                  'Global COD Fee & Warning Message',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'COD availability comes automatically from Delhivery pincode response. COD fee applies only when COD is serviceable & chosen.',
                                  style: TextStyle(fontSize: 12, color: c.textMuted),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    SizedBox(
                                      width: 210,
                                      child: TextField(
                                        controller: _codFeeCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'COD Fee (₹, 0 = Free)',
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 480,
                                      child: TextField(
                                        controller: _unservMsgCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Unserviceable Location Warning Message',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                ElevatedButton.icon(
                                  onPressed: _saving ? null : _saveSettings,
                                  icon: const Icon(Icons.save_outlined, size: 17),
                                  label: Text(_saving ? 'Saving...' : 'Save Global Settings'),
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
