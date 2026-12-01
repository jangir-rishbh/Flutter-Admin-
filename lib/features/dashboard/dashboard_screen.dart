import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import 'dashboard_models.dart';
import 'widgets/dashboard_kpi_grid.dart';
import 'widgets/dashboard_quick_actions_card.dart';
import 'widgets/dashboard_recent_orders_card.dart';

export 'dashboard_models.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardSummary? _summary;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() {
      if (refresh) {
        _refreshing = true;
      } else {
        _loading = true;
      }
      _error = null;
    });
    try {
      final res = await ApiClient.instance.dio.get(
        '/admin/dashboard/summary',
        queryParameters: refresh ? {'refresh': 'true'} : null,
      );
      final json = ApiClient.unwrapMap(res);
      if (mounted) {
        setState(() => _summary = DashboardSummary.fromJson(json));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    final c = context.colors;

    return Column(
      children: [
        AdminPageHeader(
          title: 'Dashboard',
          subtitle: 'Live business overview & key operational metrics.',
          actions: [
            if (s != null) _CacheSourceBadge(summary: s),
            OutlinedButton.icon(
              onPressed: _refreshing ? null : () => _load(refresh: true),
              icon: _refreshing
                  ? const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh_rounded, size: 16),
              label: Text(_refreshing ? 'Refreshing...' : 'Refresh Live'),
            ),
            ElevatedButton.icon(
              onPressed: () => context.go('/products'),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Manage Products'),
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(refresh: true),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.danger.withValues(alpha: 0.35)),
                    ),
                    child: Text(_error!, style: TextStyle(color: c.danger, fontSize: 13)),
                  ),
                DashboardKpiGrid(summary: s, loading: _loading),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final recentOrders = DashboardRecentOrdersCard(summary: s, loading: _loading);
                    const quickActions = DashboardQuickActionsCard();

                    if (constraints.maxWidth >= 960) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 2, child: recentOrders),
                          const SizedBox(width: 20),
                          const Expanded(flex: 1, child: quickActions),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        recentOrders,
                        const SizedBox(height: 20),
                        quickActions,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CacheSourceBadge extends StatelessWidget {
  final DashboardSummary summary;

  const _CacheSourceBadge({required this.summary});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = summary.cached ? c.success : c.info;
    final softBg = summary.cached ? c.successSoft : c.infoSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            summary.cached ? Icons.bolt_rounded : Icons.storage_rounded,
            size: 14,
            color: accent,
          ),
          const SizedBox(width: 5),
          Text(
            '${summary.cached ? 'Redis Hit' : 'Live SQL'} • ${summary.responseTimeMs.toStringAsFixed(0)}ms',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
