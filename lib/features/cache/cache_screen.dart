import 'package:flutter/material.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/kpi_card.dart';
import '../../shared/widgets/status_badge.dart';

class _TTLItemMeta {
  final String key;
  final String label;
  final String desc;
  final int defaultVal;
  final List<(String, int)> presets;

  const _TTLItemMeta({
    required this.key,
    required this.label,
    required this.desc,
    required this.defaultVal,
    required this.presets,
  });
}

class CacheScreen extends StatefulWidget {
  const CacheScreen({super.key});

  @override
  State<CacheScreen> createState() => _CacheScreenState();
}

class _CacheScreenState extends State<CacheScreen> {
  bool _loading = true;
  bool _savingSettings = false;
  bool _clearing = false;

  Map<String, dynamic> _status = {};
  Map<String, dynamic> _metrics = {};
  List<Map<String, dynamic>> _events = [];
  final _productIdCtrl = TextEditingController();

  final Map<String, TextEditingController> _ttlCtrls = {};

  static const _storefrontTTLs = [
    _TTLItemMeta(
      key: 'productDetails',
      label: 'Product Details Page',
      desc: 'Single product pages (/product/:id & slug). Auto-invalidated on admin edits.',
      defaultVal: 86400,
      presets: [('1h', 3600), ('6h', 21600), ('24h', 86400), ('7d', 604800)],
    ),
    _TTLItemMeta(
      key: 'productListings',
      label: 'Storefront Listings Grid',
      desc: 'Catalog product cards grid and category listing queries.',
      defaultVal: 300,
      presets: [('1m', 60), ('5m', 300), ('15m', 900), ('1h', 3600)],
    ),
    _TTLItemMeta(
      key: 'categories',
      label: 'Categories Taxonomy Tree',
      desc: 'Full hierarchical categories taxonomy tree.',
      defaultVal: 300,
      presets: [('2m', 120), ('5m', 300), ('30m', 1800), ('1h', 3600)],
    ),
    _TTLItemMeta(
      key: 'homepage',
      label: 'Homepage Showcase',
      desc: 'Homepage curated showcases & trending sections.',
      defaultVal: 120,
      presets: [('1m', 60), ('2m', 120), ('10m', 600), ('30m', 1800)],
    ),
  ];

  static const _adminTTLs = [
    _TTLItemMeta(
      key: 'adminProductsList',
      label: 'Admin Products Table',
      desc: 'Lean products list cache on /api/admin/products.',
      defaultVal: 300,
      presets: [('1m', 60), ('5m', 300), ('15m', 900), ('30m', 1800)],
    ),
    _TTLItemMeta(
      key: 'adminDashboardSummary',
      label: 'Admin Dashboard KPI Summary',
      desc: 'Aggregated dashboard counts & revenue summary.',
      defaultVal: 60,
      presets: [('30s', 30), ('1m', 60), ('5m', 300), ('10m', 600)],
    ),
  ];

  static const _authTTLs = [
    _TTLItemMeta(
      key: 'otpExpiry',
      label: 'OTP Code Expiry',
      desc: 'Validity duration of verification OTPs.',
      defaultVal: 300,
      presets: [('2m', 120), ('5m', 300), ('10m', 600)],
    ),
    _TTLItemMeta(
      key: 'otpCooldown',
      label: 'OTP Resend Cooldown',
      desc: 'Mandatory wait before requesting another OTP.',
      defaultVal: 30,
      presets: [('15s', 15), ('30s', 30), ('60s', 60)],
    ),
    _TTLItemMeta(
      key: 'tokenRevocation',
      label: 'Password Reset Blacklist',
      desc: 'Replay protection retention for consumed reset tokens.',
      defaultVal: 600,
      presets: [('5m', 300), ('10m', 600), ('1h', 3600)],
    ),
    _TTLItemMeta(
      key: 'refreshTokenGrace',
      label: 'Refresh Token Grace Window',
      desc: 'Multi-tab concurrency grace period on token rotation.',
      defaultVal: 15,
      presets: [('5s', 5), ('15s', 15), ('30s', 30), ('60s', 60)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    for (final m in [..._storefrontTTLs, ..._adminTTLs, ..._authTTLs]) {
      _ttlCtrls[m.key] = TextEditingController(text: m.defaultVal.toString());
    }
    _loadAll();
  }

  @override
  void dispose() {
    _productIdCtrl.dispose();
    for (final c in _ttlCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiClient.instance.dio.get('/admin/cache/status'),
        ApiClient.instance.dio.get('/admin/cache/metrics'),
        ApiClient.instance.dio.get('/admin/cache/settings'),
        ApiClient.instance.dio.get('/admin/cache/activity', queryParameters: {'limit': 15, 'page': 1}),
      ]);
      if (!mounted) return;
      final st = Map<String, dynamic>.from((ApiClient.unwrapMap(results[0])['data'] as Map?) ?? {});
      final mt = Map<String, dynamic>.from((ApiClient.unwrapMap(results[1])['data'] as Map?) ?? {});
      final cfg = Map<String, dynamic>.from((ApiClient.unwrapMap(results[2])['data'] as Map?) ?? {});
      final actData = ApiClient.unwrapMap(results[3])['data'] as Map? ?? {};
      final evts = ((actData['events'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

      for (final entry in cfg.entries) {
        if (_ttlCtrls.containsKey(entry.key)) {
          _ttlCtrls[entry.key]!.text = entry.value.toString();
        }
      }
      setState(() {
        _status = st;
        _metrics = mt;
        _events = evts;
      });
    } catch (e) {
      if (mounted) showAppToast(context, 'Failed to load cache data: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _savingSettings = true);
    try {
      final payload = <String, int>{};
      for (final entry in _ttlCtrls.entries) {
        final v = int.tryParse(entry.value.text.trim());
        if (v == null || v < 5 || v > 604800) {
          throw ApiException('${entry.key} must be between 5 and 604800 seconds');
        }
        payload[entry.key] = v;
      }
      final res = await ApiClient.instance.dio.put('/admin/cache/settings', data: payload);
      ApiClient.unwrapMap(res);
      if (mounted) showAppToast(context, 'All 10 Redis TTL settings saved live!');
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _savingSettings = false);
    }
  }

  Future<void> _clearEndpoint(String path, String msg, {bool confirm = false}) async {
    if (confirm) {
      final ok = await showConfirmDialog(
        context,
        title: 'Clear Cache',
        message: 'Are you sure you want to purge all cached catalog entries?',
        confirmLabel: 'Purge Now',
        isDanger: true,
      );
      if (!ok) return;
    }
    setState(() => _clearing = true);
    try {
      final res = await ApiClient.instance.dio.post(path);
      ApiClient.unwrapMap(res);
      if (mounted) {
        showAppToast(context, msg);
        _loadAll();
      }
    } catch (e) {
      if (mounted) showAppToast(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  String _formatDuration(int? seconds) {
    final s = seconds ?? 0;
    if (s < 60) return '${s}s';
    if (s < 3600) {
      final m = s ~/ 60;
      final r = s % 60;
      return r == 0 ? '${m}m' : '${m}m ${r}s';
    }
    if (s < 86400) return '${s ~/ 3600}h';
    return '${s ~/ 86400}d';
  }

  Widget _buildTTLSection(String title, IconData icon, Color color, List<_TTLItemMeta> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.5, color: context.colors.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final cols = context.colors;
            final count = c.maxWidth >= 780 ? 2 : 1;
            const gap = 14.0;
            final cw = (c.maxWidth - gap * (count - 1)) / count;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: items.map((m) {
                final ctrl = _ttlCtrls[m.key]!;
                final currVal = int.tryParse(ctrl.text) ?? m.defaultVal;
                return Container(
                  width: cw,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cols.surfaceSubtle.withValues(alpha: cols.isDark ? 0.5 : 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cols.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(m.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: cols.primarySoft, borderRadius: BorderRadius.circular(6)),
                            child: Text(_formatDuration(currVal),
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.primary)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(m.desc, style: TextStyle(fontSize: 11.5, color: cols.textMuted)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(suffixText: 'sec'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              children: m.presets.map((p) {
                                final active = currVal == p.$2;
                                return ChoiceChip(
                                  label: Text(p.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.white : cols.textSecondary)),
                                  selected: active,
                                  selectedColor: AppColors.primary,
                                  onSelected: (_) {
                                    setState(() => ctrl.text = p.$2.toString());
                                  },
                                  visualDensity: VisualDensity.compact,
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final connected = _status['connected'] == true;
    return Column(
      children: [
        AdminPageHeader(
          title: 'Cache & Redis Controller',
          subtitle: 'Centralized control over all 10 Redis TTL durations, metrics, purges & logs.',
          actions: [
            OutlinedButton.icon(onPressed: _loadAll, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh')),
            ElevatedButton.icon(
              onPressed: _clearing ? null : () => _clearEndpoint('/admin/cache/clear-all', 'Entire catalog cache cleared!', confirm: true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              icon: const Icon(Icons.delete_sweep_outlined, size: 16),
              label: const Text('Clear All Cache'),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    // KPI Row
                    LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 900 ? 4 : 2;
                        const gap = 14.0;
                        final cw = (c.maxWidth - gap * (cols - 1)) / cols;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            SizedBox(
                              width: cw,
                              child: KpiCard(
                                label: 'Redis Status',
                                value: connected ? 'Connected' : 'Offline',
                                subtext: '${_status['provider'] ?? 'Upstash'} • ${_status['latencyMs'] ?? 0}ms',
                                icon: Icons.bolt_rounded,
                                accentColor: connected ? AppColors.success : AppColors.danger,
                              ),
                            ),
                            SizedBox(
                              width: cw,
                              child: KpiCard(
                                label: 'Cache Hit Rate',
                                value: '${((_metrics['hitRate'] as num?) ?? 0).toStringAsFixed(1)}%',
                                subtext: '${_metrics['hits'] ?? 0} hits / ${_metrics['misses'] ?? 0} misses',
                                icon: Icons.speed_rounded,
                                accentColor: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: cw,
                              child: KpiCard(
                                label: 'Catalog Version',
                                value: 'v${_status['catalogVersion'] ?? 1}',
                                subtext: '${_status['keyStats']?['total'] ?? 0} active Redis keys',
                                icon: Icons.layers_outlined,
                                accentColor: AppColors.info,
                              ),
                            ),
                            SizedBox(
                              width: cw,
                              child: KpiCard(
                                label: 'Invalidations',
                                value: '${_metrics['invalidations'] ?? 0}',
                                subtext: 'Manual & auto purges',
                                icon: Icons.cleaning_services_outlined,
                                accentColor: AppColors.warning,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // Purge Quick Actions
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: _clearing ? null : () => _clearEndpoint('/admin/cache/clear-categories', 'Categories cache cleared'),
                              child: const Text('Clear Categories Cache'),
                            ),
                            OutlinedButton(
                              onPressed: _clearing ? null : () => _clearEndpoint('/admin/cache/clear-homepage', 'Homepage cache cleared'),
                              child: const Text('Clear Homepage Cache'),
                            ),
                            SizedBox(
                              width: 240,
                              child: TextField(
                                controller: _productIdCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(hintText: 'Product ID to clear...'),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _clearing
                                  ? null
                                  : () {
                                      final pid = _productIdCtrl.text.trim();
                                      if (pid.isNotEmpty) {
                                        _clearEndpoint('/admin/cache/clear-product/$pid', 'Cleared product #$pid cache');
                                      }
                                    },
                              child: const Text('Clear Product Cache'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Centralized 10-TTL Settings Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Central Redis TTL Controller (All Modules)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('Adjust expiration times (5s to 7 days) stored directly in Redis.',
                                style: TextStyle(fontSize: 12.5, color: context.colors.textMuted)),
                            const Divider(height: 28),
                            _buildTTLSection('1. STOREFRONT & CATALOG CACHING', Icons.shopping_bag_outlined, AppColors.success, _storefrontTTLs),
                            const Divider(height: 28),
                            _buildTTLSection('2. ADMIN PANEL PERFORMANCE CACHING', Icons.dashboard_outlined, AppColors.primary, _adminTTLs),
                            const Divider(height: 28),
                            _buildTTLSection('3. AUTHENTICATION & SECURITY (REDIS)', Icons.shield_outlined, AppColors.warning, _authTTLs),
                            const SizedBox(height: 20),
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton.icon(
                                onPressed: _savingSettings ? null : _saveSettings,
                                icon: _savingSettings
                                    ? const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Icon(Icons.save_outlined, size: 17),
                                label: Text(_savingSettings ? 'Saving...' : 'Save All TTL Settings'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Activity Logs
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Recent Cache Activity', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            if (_events.isEmpty)
                              Text('No recent cache activity logged.', style: TextStyle(color: context.colors.textMuted))
                            else
                              ..._events.map((ev) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: StatusBadge(status: (ev['eventType'] ?? '').toString()),
                                    title: Text((ev['endpoint'] ?? '').toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                                    subtitle: Text((ev['details'] ?? '').toString(), style: const TextStyle(fontSize: 11.5)),
                                    trailing: Text('${((ev['responseTimeMs'] as num?) ?? 0).toStringAsFixed(0)}ms',
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                  )),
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
