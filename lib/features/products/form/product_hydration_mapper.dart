import 'product_form_state.dart';
import 'product_presets_and_models.dart';

Map<String, dynamic> asProductMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return {};
}

String pickProductStr(List<dynamic> candidates, {String fallback = ''}) {
  for (final c in candidates) {
    if (c != null && c.toString().trim().isNotEmpty && c.toString() != 'null') {
      return c.toString().trim();
    }
  }
  return fallback;
}

List<String> safeProductStringList(dynamic v) {
  if (v is List) {
    return v.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty).toList();
  }
  return [];
}

List<MediaItem> parseProductMediaList(dynamic rawMedia, dynamic fallbackImg) {
  final out = <MediaItem>[];
  if (rawMedia is List) {
    for (int i = 0; i < rawMedia.length; i++) {
      final item = rawMedia[i];
      if (item is Map) {
        final u = (item['url'] ?? '').toString().trim();
        if (u.isNotEmpty) {
          out.add(MediaItem(
            id: (item['id'] ?? 'media-$i-${u.hashCode}').toString(),
            url: u,
            isMain: item['isMain'] == true || (i == 0 && out.isEmpty),
          ));
        }
      } else if (item is String && item.trim().isNotEmpty) {
        out.add(MediaItem(
          id: 'media-$i-${item.hashCode}',
          url: item.trim(),
          isMain: i == 0,
        ));
      }
    }
  }
  final fb = fallbackImg?.toString().trim() ?? '';
  if (out.isEmpty && fb.isNotEmpty && fb != 'null') {
    out.add(MediaItem(id: 'media-fallback', url: fb, isMain: true));
  }
  if (out.isNotEmpty && !out.any((m) => m.isMain)) {
    out[0] = out[0].copyWith(isMain: true);
  }
  return out;
}

/// Hydrates one or more linked colour variants from a GET /admin/products/:id response.
List<ProductFormState> hydrateProductsFromJson(Map<String, dynamic> p) {
  final rawDesc = asProductMap(p['descriptions']);
  final rawInv = asProductMap(p['inventory']);
  final rawShipping = asProductMap(p['shipping']);
  final rawPolicies = asProductMap(p['policies']);
  final rawFilters = asProductMap(p['filters']);
  final rawMeas = asProductMap(p['sizeMeasurements'] ?? p['size_measurements']);
  final rawSizePricing = asProductMap(p['sizePricing'] ?? p['size_pricing']);
  final rawVariantPricing = asProductMap(p['variantSizePricing'] ?? p['variant_size_pricing']);

  final specsList = <SpecPair>[];
  final specMap = <String, String>{};
  final rawSpecs = p['specifications'] ?? rawDesc['specifications'];
  if (rawSpecs is Map) {
    rawSpecs.forEach((k, v) {
      final ks = k.toString().trim();
      final vs = v?.toString().trim() ?? '';
      if (ks.isNotEmpty) {
        specsList.add(SpecPair(key: ks, value: vs));
        specMap[ks.toLowerCase()] = vs;
      }
    });
  } else if (rawSpecs is List) {
    for (final item in rawSpecs) {
      if (item is Map) {
        final ks = (item['key'] ?? item['name'] ?? '').toString().trim();
        final vs = (item['value'] ?? '').toString().trim();
        if (ks.isNotEmpty) {
          specsList.add(SpecPair(key: ks, value: vs));
          specMap[ks.toLowerCase()] = vs;
        }
      }
    }
  }

  final variants = (p['variants'] as List?) ?? [];
  final mediaItems = parseProductMediaList(p['media'], p['image']);

  String sellingPrice = (p['sellingPrice'] ?? p['price'] ?? '').toString();
  if (sellingPrice == '0' && variants.isNotEmpty) {
    sellingPrice = (variants.first['price'] ?? '').toString();
  }

  String extractedColour = '';
  if (variants.isNotEmpty && variants.first is Map) {
    final attrs = asProductMap(variants.first['attributes']);
    extractedColour = (attrs['Colour'] ?? attrs['Color'] ?? attrs['colour'] ?? attrs['color'] ?? '').toString();
  }
  if (extractedColour.isEmpty) {
    extractedColour = (rawFilters['colorFamily'] ?? rawFilters['color_family'] ?? p['colorFamily'] ?? '').toString();
  }

  List<SingleProductSizeRow> parseSizesForVariant(Map v, int vIdx, String fallbackSku) {
    final vSizes = (v['sizes'] as List?) ?? [];
    final vMap = asProductMap(rawVariantPricing[vIdx.toString()] ?? rawVariantPricing[v['sku']?.toString() ?? '']);
    return vSizes.whereType<Map>().map((s) {
      final sLabel = (s['size'] ?? s['sizeName'] ?? '').toString();
      final spInfo = asProductMap(vMap[sLabel] ?? rawSizePricing[sLabel]);
      final vSku = (v['sku'] ?? fallbackSku).toString();
      final meas = asProductMap(rawMeas[sLabel]).map((k, val) => MapEntry(k, val.toString()));
      return SingleProductSizeRow(
        size: sLabel,
        sku: pickProductStr([s['sku'], spInfo['sku'], vSku.isNotEmpty && sLabel.isNotEmpty ? '$vSku-$sLabel' : '']),
        mrp: pickProductStr([s['mrp'], spInfo['mrp'], v['mrp'], p['mrp']]),
        price: pickProductStr([s['price'], spInfo['price'], v['price'], sellingPrice]),
        costPrice: pickProductStr([s['costPrice'], spInfo['costPrice'], v['costPrice'], p['costPrice']]),
        stock: pickProductStr([s['stock'], spInfo['stock'], 0]),
        lowStock: pickProductStr([s['lowStock'], v['lowStockAlert'], p['lowStockAlert'], 5]),
        measurements: meas,
      );
    }).toList();
  }

  final baseSizes = variants.isNotEmpty && variants.first is Map
      ? parseSizesForVariant(variants.first as Map, 0, (p['sku'] ?? '').toString())
      : <SingleProductSizeRow>[];

  final isFree = rawShipping['isFreeDelivery'] == true || p['isFreeDelivery'] == true;
  final badges = safeProductStringList(rawPolicies['serviceBadges'] ?? rawPolicies['service_badges'] ?? p['serviceBadges']);

  final rawStatus = (p['status'] ?? 'active').toString().toLowerCase();
  final normStatus = (rawStatus == 'draft' || rawStatus == 'archived') ? rawStatus : 'active';

  final base = ProductFormState(
    name: (p['name'] ?? '').toString(),
    slug: (p['slug'] ?? productSlugify((p['name'] ?? '').toString())).toString(),
    categoryId: (p['categoryId'] ?? p['category_id'] as num?)?.toInt(),
    brand: pickProductStr([p['brand']], fallback: 'Ma Baba Signature'),
    countryOfOrigin: pickProductStr([p['countryOfOrigin'], p['country_of_origin'], rawFilters['countryOfOrigin']], fallback: 'India'),
    status: normStatus,
    isVariableProduct: p['isVariableProduct'] == true,
    isNew: p['isNew'] != false,
    singleProductColour: extractedColour,
    singleProductSizes: baseSizes,
    mrp: pickProductStr([p['mrp']]),
    price: sellingPrice,
    costPrice: pickProductStr([p['costPrice'], p['cost_price']]),
    pricingMode: pickProductStr([p['pricingMode'], p['pricing_mode']], fallback: 'same_price'),
    sku: pickProductStr([p['sku'], variants.isNotEmpty ? variants.first['sku'] : null, rawInv['sku']]),
    stock: pickProductStr([p['stock'], 0]),
    lowStockAlert: pickProductStr([rawInv['lowStockThreshold'], p['lowStockAlert'], 5]),
    stockStatus: pickProductStr([rawInv['stockStatus'], p['stockStatus']], fallback: 'in_stock'),
    shortDescription: pickProductStr([p['shortDescription'], rawDesc['shortDescription'], rawDesc['short_description']]),
    highlights: safeProductStringList(p['highlights'] ?? rawDesc['highlights']),
    fullDescription: pickProductStr([p['fullDescription'], rawDesc['fullDescription'], rawDesc['full_description'], p['description']]),
    specifications: specsList,
    washCare: safeProductStringList(p['washCare'] ?? rawDesc['washCare'] ?? rawDesc['wash_care']),
    packageContents: safeProductStringList(p['packageContents'] ?? rawDesc['packageContents'] ?? rawDesc['package_contents']),
    media: mediaItems,
    productVideoUrl: pickProductStr([p['videoUrl'], p['video_url']]),
    shippingClass: pickProductStr([rawShipping['shippingClass'], rawShipping['shipping_class']], fallback: isFree ? 'Free Shipping' : 'Standard'),
    weight: pickProductStr([rawShipping['weight']]),
    length: pickProductStr([rawShipping['length']]),
    width: pickProductStr([rawShipping['width']]),
    height: pickProductStr([rawShipping['height']]),
    packageType: pickProductStr([rawShipping['packageType'], rawShipping['package_type']], fallback: 'Box'),
    fragile: rawShipping['fragile'] == true,
    isFreeDelivery: isFree,
    dispatchDays: (rawShipping['dispatchDays'] ?? rawShipping['dispatch_days'] as num?)?.toInt() ?? 0,
    codEligible: rawShipping['codEligible'] != false && rawShipping['cod_eligible'] != false,
    deliveryNote: pickProductStr([rawShipping['deliveryNote'], rawShipping['delivery_note']]),
    warrantyPeriod: pickProductStr([rawPolicies['warrantyPeriod'], rawPolicies['warranty_period']], fallback: 'No Warranty'),
    returnPolicy: pickProductStr([rawPolicies['returnPolicy'], rawPolicies['return_policy']], fallback: '7 Days Return & Exchange'),
    serviceBadges: badges.isNotEmpty
        ? badges
        : (isFree
            ? ['Free Delivery', 'Cash on Delivery', '100% Original Product']
            : ['Easy Exchange', 'Cash on Delivery', '100% Original Product']),
    tags: safeProductStringList(p['tags'] ?? rawFilters['tags']),
    fabric: pickProductStr([rawFilters['fabric'], p['fabric'], specMap['fabric']]),
    pattern: pickProductStr([rawFilters['pattern'], p['pattern'], specMap['pattern']]),
    sleeve: pickProductStr([rawFilters['sleeve'], p['sleeve'], specMap['sleeve']]),
    neck: pickProductStr([rawFilters['neck'], p['neck'], specMap['neck']]),
    fit: pickProductStr([rawFilters['fit'], p['fit'], specMap['fit']]),
    occasion: pickProductStr([rawFilters['occasion'], p['occasion'], specMap['occasion']]),
    season: pickProductStr([rawFilters['season'], p['season'], specMap['season']]),
    colorFamily: pickProductStr([rawFilters['colorFamily'], rawFilters['color_family'], p['colorFamily'], extractedColour]),
    soleMaterial: pickProductStr([rawFilters['soleMaterial'], rawFilters['sole_material'], p['soleMaterial'], specMap['sole material']]),
    material: pickProductStr([rawFilters['material'], p['material'], specMap['material']]),
    cardSlots: pickProductStr([rawFilters['cardSlots'], p['cardSlots'], specMap['card slots']]),
    compartments: pickProductStr([rawFilters['compartments'], p['compartments'], specMap['compartments']]),
    closureType: pickProductStr([rawFilters['closureType'], p['closureType'], specMap['closure type']]),
    coinPocket: pickProductStr([rawFilters['coinPocket'], p['coinPocket'], specMap['coin pocket']]),
  );

  if (variants.length <= 1) return [base];

  final linked = <ProductFormState>[];
  for (int idx = 0; idx < variants.length; idx++) {
    final v = variants[idx];
    if (v is! Map) continue;
    final vAttrs = asProductMap(v['attributes']);
    final vColour = pickProductStr(
      [vAttrs['Colour'], vAttrs['Color'], vAttrs['colour'], vAttrs['color']],
      fallback: 'Colour ${idx + 1}',
    );
    final vMedia = parseProductMediaList(v['images'], v['image']);
    final vSizes = parseSizesForVariant(v, idx, base.sku);
    final clone = idx == 0 ? base : base.copyWithColourVariant(newColour: vColour);
    clone.singleProductColour = vColour;
    clone.colorFamily = vColour;
    clone.singleProductSizes = vSizes.isNotEmpty ? vSizes : baseSizes.map((e) => e.copy()).toList();
    clone.media = vMedia.isNotEmpty ? vMedia : List<MediaItem>.from(mediaItems);
    clone.sku = pickProductStr([v['sku']], fallback: base.sku);
    clone.price = pickProductStr([v['price']], fallback: base.price);
    clone.mrp = pickProductStr([v['mrp']], fallback: base.mrp);
    clone.costPrice = pickProductStr([v['costPrice']], fallback: base.costPrice);
    clone.stock = pickProductStr([v['stock']], fallback: base.stock);
    linked.add(clone);
  }

  return linked.isEmpty ? [base] : linked;
}
