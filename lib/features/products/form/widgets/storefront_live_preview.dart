import 'package:flutter/material.dart';
import '../product_form_state.dart';

/// Next.js parity Mobile Storefront Live Preview showing exactly how customers see
/// the product card & PDP hero (3:4 image, discount badge, brand, price, sizes, delivery).
class StorefrontLivePreview extends StatelessWidget {
  final ProductFormState root;
  final ProductFormState active;
  final String categoryBreadcrumb;

  const StorefrontLivePreview({
    super.key,
    required this.root,
    required this.active,
    required this.categoryBreadcrumb,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mainMedia = active.media.where((m) => m.isMain).firstOrNull ?? active.media.firstOrNull;
    final rows = active.singleProductSizes;

    String priceStr = active.price.trim();
    String mrpStr = active.mrp.trim();
    if (rows.isNotEmpty) {
      final firstPriced = rows.where((r) => (double.tryParse(r.price.trim()) ?? 0) > 0).firstOrNull ?? rows.first;
      if (firstPriced.price.trim().isNotEmpty) priceStr = firstPriced.price.trim();
      if (firstPriced.mrp.trim().isNotEmpty) mrpStr = firstPriced.mrp.trim();
    }

    final priceNum = double.tryParse(priceStr) ?? 0;
    final mrpNum = double.tryParse(mrpStr) ?? 0;
    final discount = computeDiscountPercent(mrpStr, priceStr);
    final categoryLeaf = categoryBreadcrumb.split('>').last.trim();
    final colourLabel = active.singleProductColour.trim();
    final sizes = rows.map((r) => r.size).where((s) => s.trim().isNotEmpty).toList();

    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
            child: Row(
              children: [
                const Icon(Icons.smartphone_rounded, size: 15),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Storefront Live Preview',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    colourLabel.isNotEmpty ? colourLabel : 'Default',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer),
                  ),
                ),
              ],
            ),
          ),
          AspectRatio(
            aspectRatio: 3 / 4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: cs.surfaceContainerLow,
                  child: _buildHeroImage(cs, mainMedia),
                ),
                if (discount > 0)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$discount% OFF',
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                if (active.media.length > 1)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${active.media.length} photos',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (root.brand.trim().isNotEmpty)
                      Flexible(
                        child: Text(
                          root.brand.trim().toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    if (root.brand.trim().isNotEmpty && categoryLeaf.isNotEmpty)
                      Text(' • ', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                    if (categoryLeaf.isNotEmpty)
                      Flexible(
                        child: Text(
                          categoryLeaf,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  root.name.trim().isNotEmpty ? root.name.trim() : 'Untitled Garment Product',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, height: 1.25),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      priceNum > 0 ? '₹${priceNum.round()}' : '₹0',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    if (mrpNum > priceNum) ...[
                      const SizedBox(width: 7),
                      Text(
                        '₹${mrpNum.round()}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                    if (discount > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '($discount% OFF)',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF15803D)),
                      ),
                    ],
                  ],
                ),
                if (sizes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: sizes.take(6).map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          border: Border.all(color: cs.outlineVariant),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(s, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      root.shippingClass == 'Express'
                          ? Icons.bolt_rounded
                          : (root.isFreeDelivery || root.shippingClass == 'Free Shipping'
                              ? Icons.local_shipping_outlined
                              : Icons.verified_outlined),
                      size: 13.5,
                      color: root.shippingClass == 'Express' ? const Color(0xFFB45309) : const Color(0xFF15803D),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        root.shippingClass == 'Express'
                            ? (root.isFreeDelivery ? 'Express 24h Dispatch • Free Delivery' : 'Express 24h Dispatch')
                            : (root.isFreeDelivery || root.shippingClass == 'Free Shipping'
                                ? 'Free Delivery Eligible'
                                : root.returnPolicy),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: root.shippingClass == 'Express' ? const Color(0xFFB45309) : const Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ),
                if (root.serviceBadges.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: root.serviceBadges.take(3).map((b) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(b, style: TextStyle(fontSize: 9.5, color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroImage(ColorScheme cs, MediaItem? item) {
    if (item == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.checkroom_outlined, size: 42, color: cs.onSurfaceVariant.withValues(alpha: 0.45)),
          const SizedBox(height: 6),
          Text('No main photo yet', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
        ],
      );
    }
    if (item.bytes != null) {
      return Image.memory(item.bytes!, fit: BoxFit.cover);
    }
    if (item.url.isNotEmpty) {
      return Image.network(
        item.url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Center(
          child: Icon(Icons.broken_image_outlined, size: 32, color: cs.onSurfaceVariant),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
