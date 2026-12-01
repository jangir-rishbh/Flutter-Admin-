import 'package:flutter/material.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/kpi_card.dart';
import 'user_badges.dart';

class UserProfileBanner extends StatelessWidget {
  final String fullName;
  final String email;
  final String role;
  final String status;
  final String joined;
  final dynamic id;
  final bool emailVerified;
  final String profileImg;

  const UserProfileBanner({
    super.key,
    required this.fullName,
    required this.email,
    required this.role,
    required this.status,
    required this.joined,
    required this.id,
    required this.emailVerified,
    required this.profileImg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF7C3AED),
            Color(0xFF6D28D9),
            Color(0xFF6B21A8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -50,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Wrap(
              spacing: 20,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white.withValues(alpha: 0.12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: profileImg.isNotEmpty
                          ? Image.network(
                              profileImg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.person_outline_rounded,
                                size: 46,
                                color: Colors.white.withValues(alpha: 0.72),
                              ),
                            )
                          : Icon(
                              Icons.person_outline_rounded,
                              size: 46,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                    ),
                    if (emailVerified)
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: Tooltip(
                          message: 'Email Verified',
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF6D28D9),
                                width: 2.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 240, maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            fullName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          UserRoleBadge(role: role),
                          UserStatusBadge(status: status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _BannerPill(label: 'Customer ID: #$id'),
                          _BannerPill(label: 'Joined: $joined'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UserMetricsRow extends StatelessWidget {
  final num lifetimeValue;
  final int paidOrders;
  final int totalOrders;
  final int addressesCount;
  final String? lastLoginAt;
  final bool emailVerified;

  const UserMetricsRow({
    super.key,
    required this.lifetimeValue,
    required this.paidOrders,
    required this.totalOrders,
    required this.addressesCount,
    required this.lastLoginAt,
    required this.emailVerified,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          KpiCard(
            label: 'Lifetime Value (LTV)',
            value: AppConfig.formatInr(lifetimeValue),
            icon: Icons.currency_rupee_rounded,
            accentColor: AppColors.primary,
            subtext: '$paidOrders paid orders',
          ),
          KpiCard(
            label: 'Total Orders',
            value: '$totalOrders ${totalOrders == 1 ? 'order' : 'orders'}',
            icon: Icons.shopping_bag_outlined,
            accentColor: AppColors.info,
            subtext: '$addressesCount saved addresses',
          ),
          KpiCard(
            label: 'Last Sign In',
            value: lastLoginAt != null && lastLoginAt!.isNotEmpty
                ? AppConfig.formatDate(lastLoginAt)
                : 'No recorded login',
            icon: Icons.access_time_rounded,
            accentColor: AppColors.success,
            subtext: emailVerified ? 'Email Verified' : 'Pending Verification',
          ),
        ];

        if (constraints.maxWidth >= 760) {
          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 14),
              Expanded(child: cards[1]),
              const SizedBox(width: 14),
              Expanded(child: cards[2]),
            ],
          );
        }
        return Column(
          children: [
            cards[0],
            const SizedBox(height: 12),
            cards[1],
            const SizedBox(height: 12),
            cards[2],
          ],
        );
      },
    );
  }
}

class _BannerPill extends StatelessWidget {
  final String label;

  const _BannerPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}
