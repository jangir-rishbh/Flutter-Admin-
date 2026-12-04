import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/admin_shell.dart';
import '../../shared/widgets/horizontal_scroll_box.dart';
import '../../shared/widgets/status_badge.dart';

class CouponsScreen extends StatelessWidget {
  const CouponsScreen({super.key});

  static const _mockCoupons = [
    {'code': 'WELCOME10', 'discount': '10% OFF', 'uses': '142 / 500', 'expires': '31 Dec 2026', 'status': 'Active'},
    {'code': 'FESTIVE500', 'discount': '₹500 OFF', 'uses': '88 / 200', 'expires': '15 Jan 2027', 'status': 'Active'},
    {'code': 'SUMMER20', 'discount': '20% OFF', 'uses': '300 / 300', 'expires': '01 Jun 2026', 'status': 'Inactive'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminPageHeader(
          title: 'Coupons',
          subtitle: 'Manage storefront discount codes and promotional offers.',
          actions: [
            ElevatedButton.icon(
              onPressed: () => showAppToast(context, 'Coupons backend API integration coming soon'),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Coupon'),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, tc) {
                    final minW = tc.maxWidth > 760 ? tc.maxWidth : 760.0;
                    final cols = context.colors;
                    return HorizontalScrollBox(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: minW),
                        child: DataTable(
                          headingRowHeight: 42,
                          headingRowColor: WidgetStateProperty.all(cols.surfaceSubtle),
                          columns: [
                            DataColumn(label: Text('CODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('DISCOUNT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('USAGE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('EXPIRES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                          ],
                          rows: _mockCoupons.map((c) {
                            return DataRow(cells: [
                              DataCell(Text(c['code']!, style: TextStyle(fontWeight: FontWeight.w700, color: cols.primary))),
                              DataCell(Text(c['discount']!, style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(c['uses']!)),
                              DataCell(Text(c['expires']!)),
                              DataCell(StatusBadge(status: c['status']!)),
                            ]);
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});

  static const _mockReviews = [
    {'product': 'Men Red & Black Checkered Shirt', 'user': 'Rahul Sharma', 'rating': 5, 'comment': 'Great fabric quality and exact fitting.', 'date': '28 Nov 2026'},
    {'product': 'Premium Blue Embroidered Kurta Set', 'user': 'Priya Verma', 'rating': 5, 'comment': 'Very elegant embroidery, loved it!', 'date': '29 Nov 2026'},
    {'product': 'Cute Trendy Boys Top & Bottom Sets', 'user': 'Amit Patel', 'rating': 4, 'comment': 'Soft cotton material for kids.', 'date': '30 Nov 2026'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AdminPageHeader(
          title: 'Reviews',
          subtitle: 'Customer product ratings and feedback overview.',
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(24),
            itemCount: _mockReviews.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final r = _mockReviews[i];
              final stars = r['rating'] as int;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(r['product'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Row(
                            children: List.generate(
                              5,
                              (idx) => Icon(
                                idx < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                size: 17,
                                color: AppColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(r['comment'] as String, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                      const SizedBox(height: 6),
                      Text('${r['user']} • ${r['date']}', style: TextStyle(fontSize: 11.5, color: context.colors.textMuted)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class BannersScreen extends StatelessWidget {
  const BannersScreen({super.key});

  static const _mockBanners = [
    {'id': '#1', 'title': 'Winter Ethnic Collection 2026', 'placement': 'Homepage Hero Slider', 'status': 'Active', 'clicks': '1,420'},
    {'id': '#2', 'title': 'Kids Trendy Co-ord Sets', 'placement': 'Category Showcase', 'status': 'Active', 'clicks': '890'},
    {'id': '#3', 'title': 'Mens Casual Checks Edit', 'placement': 'Mid-Page Promo', 'status': 'Draft', 'clicks': '0'},
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AdminPageHeader(
          title: 'Banners',
          subtitle: 'Storefront hero sliders & promotional banner placements.',
          actions: [
            ElevatedButton.icon(
              onPressed: () => showAppToast(context, 'Banners CMS API integration coming soon'),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Banner'),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, tc) {
                    final minW = tc.maxWidth > 760 ? tc.maxWidth : 760.0;
                    final cols = context.colors;
                    return HorizontalScrollBox(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: minW),
                        child: DataTable(
                          headingRowHeight: 42,
                          headingRowColor: WidgetStateProperty.all(cols.surfaceSubtle),
                          columns: [
                            DataColumn(label: Text('ID', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('TITLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('PLACEMENT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                            DataColumn(label: Text('CLICKS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: cols.textMuted))),
                          ],
                          rows: _mockBanners.map((b) {
                            return DataRow(cells: [
                              DataCell(Text(b['id']!, style: const TextStyle(fontWeight: FontWeight.w700))),
                              DataCell(Text(b['title']!, style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(Text(b['placement']!)),
                              DataCell(StatusBadge(status: b['status']!)),
                              DataCell(Text(b['clicks']!)),
                            ]);
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _sections = [
    (Icons.storefront_outlined, 'Store Details', 'Name, address, contact info & business hours.'),
    (Icons.assignment_return_outlined, 'Return & Exchange Policy', 'Global store return window (e.g. 7 Days Return & Exchange).'),
    (Icons.local_shipping_outlined, 'Shipping & Delivery Rules', 'Store-wide free delivery order threshold & courier rules.'),
    (Icons.payments_outlined, 'Cash on Delivery (COD)', 'Store-wide COD toggle, verification & order limits.'),
    (Icons.verified_user_outlined, 'Store Trust Badges', 'Global badges shown on product detail pages.'),
    (Icons.notifications_none_rounded, 'Alerts & Notifications', 'Low stock alerts, order emails & review alerts.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AdminPageHeader(
          title: 'Settings',
          subtitle: 'Configure store preferences, policies & operational defaults.',
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 820 ? 2 : 1;
              const gap = 14.0;
              final cw = (c.maxWidth - 48 - gap * (cols - 1)) / cols;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: _sections.map((s) {
                    return SizedBox(
                      width: cw,
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            if (s.$2 == 'Shipping & Delivery Rules') {
                              context.go('/delivery-settings');
                            } else {
                              showAppToast(context, '${s.$2} configuration panel');
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                Container(
                                  height: 44,
                                  width: 44,
                                  decoration: BoxDecoration(
                                    color: context.colors.primarySoft,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(s.$1, color: context.colors.primary, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 3),
                                      Text(s.$3, style: TextStyle(fontSize: 12, color: context.colors.textMuted)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
