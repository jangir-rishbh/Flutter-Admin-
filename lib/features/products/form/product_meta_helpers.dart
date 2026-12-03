import 'product_form_state.dart';

List<Map<String, dynamic>> computeMasterColours(List<Map<String, dynamic>> variables) {
  final found = variables.where((v) {
    final n = (v['name'] ?? '').toString().toLowerCase();
    final t = (v['variableType'] ?? '').toString().toLowerCase();
    return t == 'color' || t == 'colour' || n.contains('colou') || n.contains('color');
  }).firstOrNull;
  final vals = (found?['values'] as List?) ?? [];
  if (vals.isNotEmpty) {
    final dedup = <String, Map<String, dynamic>>{};
    for (final raw in vals.whereType<Map>()) {
      final item = Map<String, dynamic>.from(raw);
      final keyStr = (item['value'] ?? item['label'] ?? item['name'] ?? '').toString().trim();
      if (keyStr.isEmpty) continue;
      final lower = keyStr.toLowerCase();
      if (!dedup.containsKey(lower)) {
        dedup[lower] = item;
      } else if ((dedup[lower]!['colorHex'] == null || dedup[lower]!['colorHex'].toString().isEmpty) &&
          item['colorHex'] != null &&
          item['colorHex'].toString().isNotEmpty) {
        dedup[lower]!['colorHex'] = item['colorHex'];
      }
    }
    if (dedup.isNotEmpty) return dedup.values.toList();
  }
  return const [
    {'value': 'Black', 'colorHex': '#111827'},
    {'value': 'White', 'colorHex': '#F8FAFC'},
    {'value': 'Navy Blue', 'colorHex': '#1E3A8A'},
    {'value': 'Royal Blue', 'colorHex': '#2563EB'},
    {'value': 'Maroon', 'colorHex': '#7F1D1D'},
    {'value': 'Red', 'colorHex': '#DC2626'},
    {'value': 'Olive Green', 'colorHex': '#3F6212'},
    {'value': 'Beige', 'colorHex': '#D6C7B2'},
    {'value': 'Mustard Yellow', 'colorHex': '#CA8A04'},
    {'value': 'Pink', 'colorHex': '#EC4899'},
    {'value': 'Grey', 'colorHex': '#6B7280'},
  ];
}

List<String> computeAvailableSizes({
  required List<Map<String, dynamic>> categories,
  required List<Map<String, dynamic>> variables,
  required int? categoryId,
  required GarmentPresetType preset,
}) {
  final catMap = {
    for (final c in categories)
      if (c['id'] != null) (c['id'] as num).toInt(): c
  };
  final cat = categoryId != null ? catMap[categoryId] : null;
  final varIds = ((cat?['variableIds'] as List?) ?? []).map((e) => (e as num?)?.toInt()).whereType<int>().toSet();

  for (final v in variables) {
    final id = (v['id'] as num?)?.toInt();
    final name = (v['name'] ?? '').toString().toLowerCase();
    final vType = (v['variableType'] ?? '').toString().toLowerCase();
    if ((id != null && varIds.contains(id) && (name.contains('size') || vType == 'size')) ||
        (varIds.isEmpty && vType == 'size' && preset == GarmentPresetType.general)) {
      final seen = <String>{};
      final vals = <String>[];
      for (final e in (v['values'] as List?) ?? []) {
        final s = (e is Map ? (e['label'] ?? e['value'] ?? e['name'] ?? '') : e).toString().trim();
        if (s.isNotEmpty && seen.add(s.toLowerCase())) {
          vals.add(s);
        }
      }
      if (vals.isNotEmpty) return vals;
    }
  }
  return defaultSizesForPreset(preset);
}

List<String> computeCategoryMeasurementColumns({
  required List<Map<String, dynamic>> categories,
  required List<Map<String, dynamic>> attributes,
  required int? categoryId,
  required GarmentPresetType preset,
}) {
  final defaults = measurementColumnsForPreset(preset);
  if (categoryId == null || categories.isEmpty || attributes.isEmpty) {
    return defaults;
  }
  final cat = categories.where((c) => (c['id'] as num?)?.toInt() == categoryId).firstOrNull;
  final attrIds = ((cat?['attributeIds'] as List?) ?? [])
      .map((e) => (e as num?)?.toInt())
      .whereType<int>()
      .toSet();
  if (attrIds.isEmpty) return defaults;

  final customCols = <String>[];
  for (final a in attributes) {
    final aid = (a['id'] as num?)?.toInt();
    if (aid == null || !attrIds.contains(aid)) continue;
    final name = (a['name'] ?? '').toString().trim();
    if (name.isEmpty) continue;
    final key = '${a['slug'] ?? ''} $name'.toLowerCase();
    final isMeas = a['isMeasurement'] == true ||
        a['is_measurement'] == true ||
        RegExp(r'(chest|shoulder|length|waist|inseam|outseam|sleeve|hip|thigh|foot|age|width|height|bust|collar|measure)')
            .hasMatch(key);
    if (isMeas && !customCols.contains(name)) {
      customCols.add(name);
    }
  }
  return customCols.isNotEmpty ? customCols : defaults;
}

String buildCategoryBreadcrumb(List<Map<String, dynamic>> categories, int? categoryId) {
  if (categoryId == null) return '';
  final map = <int, Map<String, dynamic>>{};
  for (final c in categories) {
    final id = (c['id'] as num?)?.toInt();
    if (id != null) map[id] = c;
  }
  final parts = <String>[];
  var cur = map[categoryId];
  int guard = 0;
  while (cur != null && guard < 5) {
    parts.insert(0, (cur['name'] ?? '').toString());
    final pid = (cur['parentId'] as num?)?.toInt();
    cur = pid != null ? map[pid] : null;
    guard++;
  }
  return parts.join(' > ');
}

void syncRootFieldsToLinkedVariants(List<ProductFormState> linkedProducts) {
  if (linkedProducts.length <= 1) return;
  final r = linkedProducts.first;
  for (int i = 1; i < linkedProducts.length; i++) {
    final item = linkedProducts[i];
    item.name = r.name;
    item.slug = r.slug;
    item.categoryId = r.categoryId;
    item.brand = r.brand;
    item.countryOfOrigin = r.countryOfOrigin;
    item.status = r.status;
    item.isNew = r.isNew;
    item.shortDescription = r.shortDescription;
    item.highlights = List<String>.from(r.highlights);
    item.fullDescription = r.fullDescription;
    item.specifications = r.specifications.map((e) => SpecPair(key: e.key, value: e.value)).toList();
    item.washCare = List<String>.from(r.washCare);
    item.packageContents = List<String>.from(r.packageContents);
    item.productVideoUrl = r.productVideoUrl;
    item.shippingClass = r.shippingClass;
    item.weight = r.weight;
    item.length = r.length;
    item.width = r.width;
    item.height = r.height;
    item.packageType = r.packageType;
    item.fragile = r.fragile;
    item.isFreeDelivery = r.isFreeDelivery;
    item.warrantyPeriod = r.warrantyPeriod;
    item.returnPolicy = r.returnPolicy;
    item.serviceBadges = List<String>.from(r.serviceBadges);
    item.tags = List<String>.from(r.tags);
    item.fabric = r.fabric;
    item.fit = r.fit;
    item.pattern = r.pattern;
    item.neck = r.neck;
    item.sleeve = r.sleeve;
    item.occasion = r.occasion;
    item.season = r.season;
    item.soleMaterial = r.soleMaterial;
    item.material = r.material;
    item.cardSlots = r.cardSlots;
    item.compartments = r.compartments;
    item.closureType = r.closureType;
    item.coinPocket = r.coinPocket;
  }
}
