import 'product_form_state.dart';
import 'product_presets_and_models.dart';

/// Converts active form + all linked colour variants into the Django Admin API payload.
Map<String, dynamic> buildProductApiPayload({
  required ProductFormState root,
  required List<ProductFormState> linkedVariants,
  bool forceDraft = false,
}) {
  final finalStatus = forceDraft ? 'draft' : root.status;
  final effectiveSku = root.sku.trim().isNotEmpty
      ? root.sku.trim()
      : generateProductSku(root.name, root.brand);

  final effectiveSlug = root.slug.trim().isNotEmpty
      ? root.slug.trim()
      : productSlugify(root.name);

  final sizeMeasurements = <String, Map<String, String>>{};
  for (final item in linkedVariants) {
    for (final s in item.singleProductSizes) {
      final nonEmpty = Map<String, String>.fromEntries(
        s.measurements.entries.where((e) => e.value.trim().isNotEmpty),
      );
      if (nonEmpty.isNotEmpty) {
        sizeMeasurements[s.size] = nonEmpty;
      }
    }
  }

  final specsPayload = <String, String>{};
  for (final sp in root.specifications) {
    if (sp.key.trim().isNotEmpty && sp.value.trim().isNotEmpty) {
      specsPayload[sp.key.trim()] = sp.value.trim();
    }
  }
  if (root.countryOfOrigin.trim().isNotEmpty) {
    specsPayload.putIfAbsent('Country of Origin', () => root.countryOfOrigin.trim());
  }

  final payload = <String, dynamic>{
    'name': root.name.trim(),
    'slug': effectiveSlug,
    'categoryId': root.categoryId,
    'brand': root.brand.trim().isEmpty ? null : root.brand.trim(),
    'countryOfOrigin': root.countryOfOrigin.trim().isEmpty ? 'India' : root.countryOfOrigin.trim(),
    'status': finalStatus,
    'isActive': finalStatus == 'active',
    'isNew': root.isNew,
    'sku': effectiveSku,
    if (root.productVideoUrl.trim().isNotEmpty) 'videoUrl': root.productVideoUrl.trim(),
    'shortDescription': root.shortDescription.trim(),
    'fullDescription': root.fullDescription.trim(),
    'description': root.fullDescription.trim().isNotEmpty ? root.fullDescription.trim() : root.shortDescription.trim(),
    'highlights': root.highlights.where((e) => e.trim().isNotEmpty).toList(),
    'washCare': root.washCare.where((e) => e.trim().isNotEmpty).toList(),
    'packageContents': root.packageContents.where((e) => e.trim().isNotEmpty).toList(),
    'specifications': specsPayload,
    'descriptions': {
      'shortDescription': root.shortDescription.trim(),
      'fullDescription': root.fullDescription.trim(),
      'highlights': root.highlights.where((e) => e.trim().isNotEmpty).toList(),
      'washCare': root.washCare.where((e) => e.trim().isNotEmpty).toList(),
      'packageContents': root.packageContents.where((e) => e.trim().isNotEmpty).toList(),
    },
    'shipping': {
      'shippingClass': root.shippingClass,
      'weight': double.tryParse(root.weight.trim()),
      'length': double.tryParse(root.length.trim()),
      'width': double.tryParse(root.width.trim()),
      'height': double.tryParse(root.height.trim()),
      'packageType': root.packageType,
      'fragile': root.fragile,
      'isFreeDelivery': root.isFreeDelivery || root.shippingClass == 'Free Shipping',
      'dispatchDays': root.dispatchDays,
      'codEligible': root.codEligible,
      if (root.deliveryNote.trim().isNotEmpty) 'deliveryNote': root.deliveryNote.trim(),
    },
    'policies': {
      'warrantyPeriod': root.warrantyPeriod,
      'returnPolicy': root.returnPolicy,
      'serviceBadges': root.serviceBadges,
    },
    'lowStockAlert': int.tryParse(root.lowStockAlert.trim()) ?? 5,
    'lowStockThreshold': int.tryParse(root.lowStockAlert.trim()) ?? 5,
    'filters': {
      if (root.tags.isNotEmpty) 'tags': root.tags,
      if (root.fabric.isNotEmpty) 'fabric': root.fabric,
      if (root.pattern.isNotEmpty) 'pattern': root.pattern,
      if (root.sleeve.isNotEmpty) 'sleeve': root.sleeve,
      if (root.neck.isNotEmpty) 'neck': root.neck,
      if (root.fit.isNotEmpty) 'fit': root.fit,
      if (root.occasion.isNotEmpty) 'occasion': root.occasion,
      if (root.season.isNotEmpty) 'season': root.season,
      if (root.colorFamily.isNotEmpty) 'colorFamily': root.colorFamily,
      if (root.soleMaterial.isNotEmpty) 'soleMaterial': root.soleMaterial,
      if (root.material.isNotEmpty) 'material': root.material,
      if (root.cardSlots.isNotEmpty) 'cardSlots': root.cardSlots,
      if (root.compartments.isNotEmpty) 'compartments': root.compartments,
      if (root.closureType.isNotEmpty) 'closureType': root.closureType,
      if (root.coinPocket.isNotEmpty) 'coinPocket': root.coinPocket,
    },
    if (sizeMeasurements.isNotEmpty) 'sizeMeasurements': sizeMeasurements,
  };

  if (linkedVariants.length > 1) {
    _attachMultiVariantFields(payload, effectiveSku, root, linkedVariants);
  } else {
    _attachSingleVariantFields(payload, effectiveSku, root);
  }

  return payload;
}

void _attachMultiVariantFields(
  Map<String, dynamic> payload,
  String effectiveSku,
  ProductFormState root,
  List<ProductFormState> linkedVariants,
) {
  final variantsList = <Map<String, dynamic>>[];
  final sizePricing = <String, dynamic>{};
  final variantSizePricing = <String, Map<String, dynamic>>{};
  List<Map<String, dynamic>> firstMediaJson = [];

  int totalStock = 0;
  double? minPrice;
  double? minMrp;

  for (int vIdx = 0; vIdx < linkedVariants.length; vIdx++) {
    final item = linkedVariants[vIdx];
    final vMedia = item.media.where((m) => m.url.isNotEmpty).toList();
    final mainUrl = vMedia
        .firstWhere(
          (m) => m.isMain,
          orElse: () => vMedia.isNotEmpty ? vMedia.first : const MediaItem(id: '', url: ''),
        )
        .url;
    if (vIdx == 0 && vMedia.isNotEmpty) {
      firstMediaJson = vMedia.map((m) => {'url': m.url, 'isMain': m.isMain}).toList();
    }
    final cName = item.singleProductColour.trim().isNotEmpty ? item.singleProductColour.trim() : 'Colour ${vIdx + 1}';
    final vSku = item.sku.trim().isNotEmpty ? item.sku.trim() : '$effectiveSku-${vIdx + 1}';

    int vStock = int.tryParse(item.stock.trim()) ?? 0;
    double vPrice = double.tryParse(item.price.trim()) ?? 0;
    double? vMrp = double.tryParse(item.mrp.trim());
    final double? vCost = double.tryParse(item.costPrice.trim());

    final sizesJson = <Map<String, dynamic>>[];
    if (item.singleProductSizes.isNotEmpty) {
      final vMap = <String, dynamic>{};
      vStock = 0;
      final validPrices = <double>[];
      final validMrps = <double>[];
      for (final s in item.singleProductSizes) {
        final sStock = int.tryParse(s.stock.trim()) ?? 0;
        final sPrice = double.tryParse(s.price.trim());
        final sMrp = double.tryParse(s.mrp.trim());
        final sCost = double.tryParse(s.costPrice.trim());
        vStock += sStock;
        if (sPrice != null && sPrice > 0) validPrices.add(sPrice);
        if (sMrp != null && sMrp > 0) validMrps.add(sMrp);

        final sSku = s.sku.trim().isNotEmpty ? s.sku.trim() : '$vSku-${s.size}';
        sizesJson.add({
          'size': s.size,
          'sizeName': s.size,
          'sku': sSku,
          'stock': sStock,
          if (sMrp != null) 'mrp': sMrp,
          if (sPrice != null) 'price': sPrice,
          if (sCost != null) 'costPrice': sCost,
        });
        vMap[s.size] = {
          'mrp': s.mrp,
          'price': s.price,
          'costPrice': s.costPrice,
          'sku': sSku,
          'stock': s.stock,
        };
        sizePricing.putIfAbsent(s.size, () => vMap[s.size]);
      }
      if (validPrices.isNotEmpty) vPrice = validPrices.reduce((a, b) => a < b ? a : b);
      if (validMrps.isNotEmpty) vMrp = validMrps.reduce((a, b) => a < b ? a : b);
      variantSizePricing[vIdx.toString()] = vMap;
      variantSizePricing[vSku] = vMap;
    }

    totalStock += vStock;
    if (vPrice > 0 && (minPrice == null || vPrice < minPrice)) minPrice = vPrice;
    if (vMrp != null && vMrp > 0 && (minMrp == null || vMrp < minMrp)) minMrp = vMrp;

    variantsList.add({
      'sku': vSku,
      'price': vPrice,
      if (vMrp != null) 'mrp': vMrp,
      if (vCost != null) 'costPrice': vCost,
      'stock': vStock,
      'attributes': {'Colour': cName},
      if (sizesJson.isNotEmpty) 'sizes': sizesJson,
      'images': vMedia.map((m) => m.url).toList(),
      'image': mainUrl.isNotEmpty ? mainUrl : null,
      'sortOrder': vIdx,
    });
  }

  payload['isVariableProduct'] = true;
  payload['pricingMode'] = 'variant_price';
  payload['price'] = minPrice ?? (double.tryParse(root.price.trim()) ?? 0);
  payload['sellingPrice'] = payload['price'];
  if (minMrp != null) payload['mrp'] = minMrp;
  final rootCostNum = double.tryParse(root.costPrice.trim()) ??
      linkedVariants.map((v) => double.tryParse(v.costPrice.trim())).whereType<double>().firstOrNull;
  if (rootCostNum != null) payload['costPrice'] = rootCostNum;
  final minLowVals = <int>[];
  for (final item in linkedVariants) {
    for (final s in item.singleProductSizes) {
      final lw = int.tryParse(s.lowStock.trim());
      if (lw != null && lw > 0) minLowVals.add(lw);
    }
  }
  final resolvedLow = minLowVals.isNotEmpty
      ? minLowVals.reduce((a, b) => a < b ? a : b)
      : (int.tryParse(root.lowStockAlert.trim()) ?? 5);
  payload['lowStockAlert'] = resolvedLow;
  payload['lowStockThreshold'] = resolvedLow;

  payload['stock'] = totalStock;
  payload['stockStatus'] = totalStock > 0 ? 'in_stock' : 'out_of_stock';
  if (firstMediaJson.isNotEmpty) {
    payload['media'] = firstMediaJson;
    payload['image'] = variantsList.first['image'];
  }
  payload['variants'] = variantsList;
  if (sizePricing.isNotEmpty) payload['sizePricing'] = sizePricing;
  if (variantSizePricing.isNotEmpty) payload['variantSizePricing'] = variantSizePricing;
}

void _attachSingleVariantFields(
  Map<String, dynamic> payload,
  String effectiveSku,
  ProductFormState root,
) {
  final uploadedMedia = root.media.where((m) => m.url.isNotEmpty).toList();
  final primary = uploadedMedia.firstWhere(
    (m) => m.isMain,
    orElse: () => uploadedMedia.isNotEmpty ? uploadedMedia.first : const MediaItem(id: '', url: ''),
  );
  if (uploadedMedia.isNotEmpty) {
    payload['media'] = uploadedMedia.map((m) => {'url': m.url, 'isMain': m.isMain}).toList();
    payload['image'] = primary.url;
  }

  if (root.singleProductSizes.isNotEmpty) {
    int totalStock = 0;
    final validPrices = <double>[];
    final validMrps = <double>[];
    final validCosts = <double>[];
    final lowVals = <int>[];
    final sizePricing = <String, dynamic>{};
    final sizesJson = <Map<String, dynamic>>[];

    for (final s in root.singleProductSizes) {
      final st = int.tryParse(s.stock.trim()) ?? 0;
      final pr = double.tryParse(s.price.trim());
      final mr = double.tryParse(s.mrp.trim());
      final co = double.tryParse(s.costPrice.trim());
      final lw = int.tryParse(s.lowStock.trim());

      totalStock += st;
      if (pr != null && pr > 0) validPrices.add(pr);
      if (mr != null && mr > 0) validMrps.add(mr);
      if (co != null && co > 0) validCosts.add(co);
      if (lw != null && lw > 0) lowVals.add(lw);

      final sSku = s.sku.trim().isNotEmpty ? s.sku.trim() : '$effectiveSku-${s.size}';
      sizesJson.add({
        'size': s.size,
        'sizeName': s.size,
        'sku': sSku,
        'stock': st,
        if (mr != null) 'mrp': mr,
        if (pr != null) 'price': pr,
        if (co != null) 'costPrice': co,
      });
      sizePricing[s.size] = {
        'mrp': s.mrp,
        'price': s.price,
        'costPrice': s.costPrice,
        'sku': sSku,
        'stock': s.stock,
      };
    }

    final effPrice = validPrices.isNotEmpty
        ? validPrices.reduce((a, b) => a < b ? a : b)
        : (double.tryParse(root.price.trim()) ?? 0);
    final effMrp = validMrps.isNotEmpty
        ? validMrps.reduce((a, b) => a < b ? a : b)
        : double.tryParse(root.mrp.trim());
    final effCost = validCosts.isNotEmpty
        ? validCosts.reduce((a, b) => a < b ? a : b)
        : double.tryParse(root.costPrice.trim());
    final minLow = lowVals.isNotEmpty
        ? lowVals.reduce((a, b) => a < b ? a : b)
        : (int.tryParse(root.lowStockAlert.trim()) ?? 5);

    payload['isVariableProduct'] = true;
    payload['price'] = effPrice;
    payload['sellingPrice'] = effPrice;
    if (effMrp != null) payload['mrp'] = effMrp;
    if (effCost != null) payload['costPrice'] = effCost;
    payload['stock'] = totalStock;
    payload['stockStatus'] = totalStock > 0 ? 'in_stock' : 'out_of_stock';
    payload['lowStockAlert'] = minLow;
    payload['lowStockThreshold'] = minLow;
    payload['pricingMode'] = validPrices.toSet().length > 1 ? 'different_price' : 'same_price';
    payload['sizePricing'] = sizePricing;
    payload['variants'] = [
      {
        'sku': effectiveSku,
        'price': effPrice,
        if (effMrp != null) 'mrp': effMrp,
        if (effCost != null) 'costPrice': effCost,
        'stock': totalStock,
        'attributes': {
          if (root.singleProductColour.trim().isNotEmpty) 'Colour': root.singleProductColour.trim(),
        },
        'sizes': sizesJson,
        'images': uploadedMedia.map((m) => m.url).toList(),
        'image': primary.url.isNotEmpty ? primary.url : null,
        'sortOrder': 0,
      }
    ];
  } else {
    final effPrice = double.tryParse(root.price.trim()) ?? 0;
    final effMrp = double.tryParse(root.mrp.trim());
    final effCost = double.tryParse(root.costPrice.trim());
    final effStock = int.tryParse(root.stock.trim()) ?? 0;

    payload['isVariableProduct'] = false;
    payload['price'] = effPrice;
    payload['sellingPrice'] = effPrice;
    if (effMrp != null) payload['mrp'] = effMrp;
    if (effCost != null) payload['costPrice'] = effCost;
    payload['stock'] = effStock;
    payload['stockStatus'] = effStock > 0 ? 'in_stock' : 'out_of_stock';
    payload['variants'] = [
      {
        'sku': effectiveSku,
        'price': effPrice,
        if (effMrp != null) 'mrp': effMrp,
        if (effCost != null) 'costPrice': effCost,
        'stock': effStock,
        'attributes': {
          if (root.singleProductColour.trim().isNotEmpty) 'Colour': root.singleProductColour.trim(),
        },
        'images': uploadedMedia.map((m) => m.url).toList(),
        'image': primary.url.isNotEmpty ? primary.url : null,
        'sortOrder': 0,
      }
    ];
  }
}
