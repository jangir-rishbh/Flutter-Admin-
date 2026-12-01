import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import 'widgets/user_account_controls_card.dart';
import 'widgets/user_addresses_card.dart';
import 'widgets/user_order_history_card.dart';
import 'widgets/user_personal_info_card.dart';
import 'widgets/user_profile_banner.dart';

class UserDetailScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic>? initialData;

  const UserDetailScreen({
    super.key,
    required this.userId,
    this.initialData,
  });

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _user = Map<String, dynamic>.from(widget.initialData!);
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.dio.get('/admin/users/${widget.userId}');
      final json = ApiClient.unwrapMap(res);
      final data = json['data'];
      if (mounted) {
        setState(() {
          _user = data is Map ? Map<String, dynamic>.from(data) : null;
          if (_user == null) {
            _error = 'The user you are looking for does not exist.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _user = null;
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final u = _user;
    final fullName = u != null
        ? (u['fullName'] ?? u['name'] ?? u['email'] ?? 'User #${widget.userId}').toString()
        : 'User #${widget.userId}';

    return Column(
      children: [
        AdminPageHeader(
          title: 'Customer Profile',
          subtitle: u != null
              ? 'Viewing account and orders for $fullName'
              : 'User account details & administrative controls',
          actions: [
            OutlinedButton.icon(
              onPressed: () => context.go('/users'),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Back to Users'),
            ),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text(
                        'Loading customer profile...',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )
              : u == null
                  ? _UserNotFoundView(error: _error)
                  : _UserDetailBody(
                      userId: widget.userId,
                      user: u,
                      fullName: fullName,
                      colors: c,
                      onReload: _load,
                    ),
        ),
      ],
    );
  }
}

class _UserNotFoundView extends StatelessWidget {
  final String? error;

  const _UserNotFoundView({this.error});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: c.dangerSoft,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.danger.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: c.danger.withValues(alpha: 0.14),
                child: Icon(Icons.error_outline_rounded, size: 30, color: c.danger),
              ),
              const SizedBox(height: 14),
              Text(
                'User Not Found',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                error ?? 'The user you are looking for does not exist.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => context.go('/users'),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back to All Users'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserDetailBody extends StatelessWidget {
  final String userId;
  final Map<String, dynamic> user;
  final String fullName;
  final AppAdaptiveColors colors;
  final Future<void> Function() onReload;

  const _UserDetailBody({
    required this.userId,
    required this.user,
    required this.fullName,
    required this.colors,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    final email = (user['email'] ?? '').toString();
    final phone = (user['phone'] ?? '').toString();
    final role = (user['role'] ?? 'customer').toString().toLowerCase();
    final status = (user['status'] ?? 'active').toString().toLowerCase();
    final joined = (user['joined'] ?? AppConfig.formatDate(user['createdAt']?.toString())).toString();
    final lastLoginAt = user['lastLoginAt']?.toString();
    final emailVerified = user['emailVerified'] == true;
    final profileImg = (user['profileImageUrl'] ?? '').toString().trim();
    final ltv = (user['lifetimeValue'] as num?) ?? (user['totalSpent'] as num?) ?? 0;
    final paidOrders = (user['paidOrders'] as num?)?.toInt() ?? 0;
    final orders = ((user['orders'] as List?) ?? []).whereType<Map>().toList();
    final addresses = ((user['addresses'] as List?) ?? []).whereType<Map>().toList();
    final totalOrders = (user['totalOrders'] as num?)?.toInt() ?? orders.length;
    final gender = (user['gender'] ?? '').toString().trim();
    final dob = (user['dob'] ?? '').toString().trim();

    final sections = <Widget>[
      Row(
        children: [
          InkWell(
            onTap: () => context.go('/users'),
            child: Text(
              'USERS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: colors.textMuted,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.chevron_right_rounded, size: 15, color: colors.textMuted),
          ),
          Flexible(
            child: Text(
              fullName,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      RepaintBoundary(
        child: UserProfileBanner(
          fullName: fullName,
          email: email,
          role: role,
          status: status,
          joined: joined,
          id: user['id'],
          emailVerified: emailVerified,
          profileImg: profileImg,
        ),
      ),
      RepaintBoundary(
        child: UserMetricsRow(
          lifetimeValue: ltv,
          paidOrders: paidOrders,
          totalOrders: totalOrders,
          addressesCount: addresses.length,
          lastLoginAt: lastLoginAt,
          emailVerified: emailVerified,
        ),
      ),
      LayoutBuilder(
        builder: (context, constraints) {
          final leftCol = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RepaintBoundary(child: UserOrderHistoryCard(orders: orders)),
              const SizedBox(height: 20),
              RepaintBoundary(child: UserAddressesCard(addresses: addresses)),
            ],
          );

          final rightCol = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RepaintBoundary(
                child: UserPersonalInfoCard(
                  fullName: fullName,
                  email: email,
                  phone: phone,
                  gender: gender,
                  dob: dob,
                  joined: joined,
                ),
              ),
              const SizedBox(height: 20),
              RepaintBoundary(
                child: UserAccountControlsCard(
                  userId: userId,
                  numericUserId: (user['id'] as num?)?.toInt(),
                  fullName: fullName,
                  email: email,
                  initialRole: role,
                  initialStatus: status,
                  onReload: onReload,
                ),
              ),
            ],
          );

          if (constraints.maxWidth >= 980) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 17, child: leftCol),
                const SizedBox(width: 20),
                Expanded(flex: 10, child: rightCol),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rightCol,
              const SizedBox(height: 20),
              leftCol,
            ],
          );
        },
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: sections.length,
      separatorBuilder: (_, __) => const SizedBox(height: 18),
      itemBuilder: (_, index) => sections[index],
    );
  }
}
