import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class UserAddressesCard extends StatelessWidget {
  final List<Map> addresses;

  const UserAddressesCard({super.key, required this.addresses});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 17, color: c.primary),
                          const SizedBox(width: 8),
                          Text(
                            'DELIVERY ADDRESSES',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              color: c.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${addresses.length} saved delivery destinations.',
                        style: TextStyle(fontSize: 12, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(
                    '${addresses.length} total',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: c.border),
            const SizedBox(height: 14),
            if (addresses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Icon(Icons.location_off_outlined, size: 30, color: c.textMuted.withValues(alpha: 0.5)),
                    const SizedBox(height: 8),
                    Text(
                      'No saved addresses on file.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textMuted),
                    ),
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCols = constraints.maxWidth >= 520;
                  final cardWidth = twoCols ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: addresses.map((addr) {
                      final isDefault = addr['isDefault'] == true;
                      final label = (addr['label'] ?? addr['addressType'] ?? 'Home').toString();
                      final addrPhone = (addr['phone'] ?? '').toString().trim();
                      final city = (addr['city'] ?? '').toString();
                      final state = (addr['state'] ?? '').toString();
                      final pin = (addr['pincode'] ?? '').toString();
                      final country = (addr['country'] ?? 'India').toString();
                      return SizedBox(
                        width: cardWidth,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDefault ? c.primarySoft.withValues(alpha: 0.45) : c.surfaceSubtle,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDefault ? c.primary.withValues(alpha: 0.45) : c.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    label.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: c.textSecondary,
                                    ),
                                  ),
                                  if (isDefault)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: c.primarySoft,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'Default',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: c.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                (addr['fullName'] ?? '').toString(),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              if (addrPhone.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Phone: $addrPhone',
                                  style: TextStyle(fontSize: 11.5, color: c.textMuted),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                (addr['addressLine'] ?? '—').toString(),
                                style: TextStyle(fontSize: 12, height: 1.4, color: c.textSecondary),
                              ),
                              Text(
                                '$city, $state — $pin',
                                style: TextStyle(fontSize: 12, color: c.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                country,
                                style: TextStyle(fontSize: 11.5, color: c.textMuted),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
