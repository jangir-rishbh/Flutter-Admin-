import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'product_form_state.dart';
import 'product_hydration_mapper.dart';

class ProductDraftCodec {
  static const _draftStorageKey = 'mababa_new_admin_product_draft_v1';

  static Map<String, dynamic> toDraftJson(ProductFormState f) => {
        'name': f.name,
        'slug': f.slug,
        'categoryId': f.categoryId,
        'brand': f.brand,
        'countryOfOrigin': f.countryOfOrigin,
        'status': f.status,
        'singleProductColour': f.singleProductColour,
        'singleProductSizes': f.singleProductSizes.map((e) => e.toJson()).toList(),
        'mrp': f.mrp,
        'price': f.price,
        'costPrice': f.costPrice,
        'sku': f.sku,
        'stock': f.stock,
        'lowStockAlert': f.lowStockAlert,
        'shortDescription': f.shortDescription,
        'highlights': f.highlights,
        'fullDescription': f.fullDescription,
        'specifications': f.specifications.map((e) => e.toJson()).toList(),
        'washCare': f.washCare,
        'packageContents': f.packageContents,
        'media': f.media.where((m) => m.url.isNotEmpty).map((e) => e.toJson()).toList(),
        'shippingClass': f.shippingClass,
        'weight': f.weight,
        'length': f.length,
        'width': f.width,
        'height': f.height,
        'isFreeDelivery': f.isFreeDelivery,
        'warrantyPeriod': f.warrantyPeriod,
        'returnPolicy': f.returnPolicy,
        'serviceBadges': f.serviceBadges,
        'fabric': f.fabric,
        'fit': f.fit,
        'pattern': f.pattern,
        'neck': f.neck,
        'sleeve': f.sleeve,
        'occasion': f.occasion,
        'season': f.season,
        'soleMaterial': f.soleMaterial,
        'material': f.material,
        'cardSlots': f.cardSlots,
        'compartments': f.compartments,
        'closureType': f.closureType,
        'coinPocket': f.coinPocket,
      };

  static ProductFormState fromDraftJson(Map<String, dynamic> m) => ProductFormState(
        name: (m['name'] ?? '').toString(),
        slug: (m['slug'] ?? '').toString(),
        categoryId: (m['categoryId'] as num?)?.toInt(),
        brand: (m['brand'] ?? 'Ma Baba Signature').toString(),
        countryOfOrigin: (m['countryOfOrigin'] ?? 'India').toString(),
        status: (m['status'] ?? 'active').toString(),
        singleProductColour: (m['singleProductColour'] ?? '').toString(),
        singleProductSizes: ((m['singleProductSizes'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => SingleProductSizeRow.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        mrp: (m['mrp'] ?? '').toString(),
        price: (m['price'] ?? '').toString(),
        costPrice: (m['costPrice'] ?? '').toString(),
        sku: (m['sku'] ?? '').toString(),
        stock: (m['stock'] ?? '25').toString(),
        lowStockAlert: (m['lowStockAlert'] ?? '5').toString(),
        shortDescription: (m['shortDescription'] ?? '').toString(),
        highlights: safeProductStringList(m['highlights']),
        fullDescription: (m['fullDescription'] ?? '').toString(),
        specifications: ((m['specifications'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => SpecPair.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        washCare: safeProductStringList(m['washCare']),
        packageContents: safeProductStringList(m['packageContents']),
        media: ((m['media'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        shippingClass: (m['shippingClass'] ?? 'Standard').toString(),
        weight: (m['weight'] ?? '').toString(),
        length: (m['length'] ?? '').toString(),
        width: (m['width'] ?? '').toString(),
        height: (m['height'] ?? '').toString(),
        isFreeDelivery: m['isFreeDelivery'] == true,
        warrantyPeriod: (m['warrantyPeriod'] ?? 'No Warranty').toString(),
        returnPolicy: (m['returnPolicy'] ?? '7 Days Return & Exchange').toString(),
        serviceBadges: safeProductStringList(m['serviceBadges']),
        fabric: (m['fabric'] ?? '').toString(),
        fit: (m['fit'] ?? '').toString(),
        pattern: (m['pattern'] ?? '').toString(),
        neck: (m['neck'] ?? '').toString(),
        sleeve: (m['sleeve'] ?? '').toString(),
        occasion: (m['occasion'] ?? '').toString(),
        season: (m['season'] ?? '').toString(),
        soleMaterial: (m['soleMaterial'] ?? '').toString(),
        material: (m['material'] ?? '').toString(),
        cardSlots: (m['cardSlots'] ?? '').toString(),
        compartments: (m['compartments'] ?? '').toString(),
        closureType: (m['closureType'] ?? '').toString(),
        coinPocket: (m['coinPocket'] ?? '').toString(),
      );

  static Future<void> saveLocalDraft(List<ProductFormState> linked) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode({
        'savedAt': DateTime.now().toIso8601String(),
        'linked': linked.map(toDraftJson).toList(),
      });
      await prefs.setString(_draftStorageKey, raw);
    } catch (_) {}
  }

  static Future<List<ProductFormState>?> loadLocalDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftStorageKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = (decoded['linked'] as List?) ?? [];
      if (list.isEmpty) return null;
      return list
          .whereType<Map>()
          .map((e) => fromDraftJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearLocalDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftStorageKey);
    } catch (_) {}
  }
}
