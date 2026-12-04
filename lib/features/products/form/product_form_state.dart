import 'product_draft_codec.dart';
import 'product_hydration_mapper.dart';
import 'product_payload_builder.dart';
import 'product_presets_and_models.dart';

export 'product_presets_and_models.dart';

class ProductFormState {
  // Basic
  String name;
  String slug;
  int? categoryId;
  String brand;
  String countryOfOrigin;
  String status; // draft, active, archived
  bool isVariableProduct;
  bool isNew;
  String singleProductColour;
  List<SingleProductSizeRow> singleProductSizes;

  // Pricing & Inventory (root / non-size fallback)
  String mrp;
  String price;
  String costPrice;
  String pricingMode;
  String sku;
  String stock;
  String lowStockAlert;
  String stockStatus;

  // Descriptions & Attributes
  String shortDescription;
  List<String> highlights;
  String fullDescription;
  List<SpecPair> specifications;
  List<String> washCare;
  List<String> packageContents;

  // Media
  List<MediaItem> media;
  String productVideoUrl;

  // Shipping
  String shippingClass;
  String weight;
  String length;
  String width;
  String height;
  String packageType;
  bool fragile;
  bool isFreeDelivery;
  int dispatchDays;
  bool codEligible;
  String deliveryNote;

  // Policies
  String warrantyPeriod;
  String returnPolicy;
  List<String> serviceBadges;

  // Filters & Category Attributes
  List<String> tags;
  String fabric;
  String pattern;
  String sleeve;
  String neck;
  String fit;
  String occasion;
  String season;
  String colorFamily;
  String soleMaterial;
  String material;
  String cardSlots;
  String compartments;
  String closureType;
  String coinPocket;

  ProductFormState({
    this.name = '',
    this.slug = '',
    this.categoryId,
    this.brand = 'Ma Baba Signature',
    this.countryOfOrigin = 'India',
    this.status = 'active',
    this.isVariableProduct = false,
    this.isNew = true,
    this.singleProductColour = '',
    List<SingleProductSizeRow>? singleProductSizes,
    this.mrp = '',
    this.price = '',
    this.costPrice = '',
    this.pricingMode = 'same_price',
    this.sku = '',
    this.stock = '25',
    this.lowStockAlert = '5',
    this.stockStatus = 'in_stock',
    this.shortDescription = '',
    List<String>? highlights,
    this.fullDescription = '',
    List<SpecPair>? specifications,
    List<String>? washCare,
    List<String>? packageContents,
    List<MediaItem>? media,
    this.productVideoUrl = '',
    this.shippingClass = 'Standard',
    this.weight = '',
    this.length = '',
    this.width = '',
    this.height = '',
    this.packageType = 'Box',
    this.fragile = false,
    this.isFreeDelivery = false,
    this.dispatchDays = 0,
    this.codEligible = true,
    this.deliveryNote = '',
    this.warrantyPeriod = 'No Warranty',
    this.returnPolicy = '7 Days Return & Exchange',
    List<String>? serviceBadges,
    List<String>? tags,
    this.fabric = '',
    this.pattern = '',
    this.sleeve = '',
    this.neck = '',
    this.fit = '',
    this.occasion = '',
    this.season = '',
    this.colorFamily = '',
    this.soleMaterial = '',
    this.material = '',
    this.cardSlots = '',
    this.compartments = '',
    this.closureType = '',
    this.coinPocket = '',
  })  : singleProductSizes = singleProductSizes ?? [],
        highlights = highlights ?? [],
        specifications = specifications ?? [],
        washCare = washCare ?? [],
        packageContents = packageContents ?? [],
        media = media ?? [],
        serviceBadges = serviceBadges ?? ['Easy Exchange', 'Cash on Delivery', '100% Original Product'],
        tags = tags ?? [];

  ProductFormState copyWithColourVariant({String? newColour}) {
    final freshSizes = singleProductSizes.map((s) {
      final cloned = s.copy();
      cloned.sku = '';
      return cloned;
    }).toList();

    return ProductFormState(
      name: name,
      slug: slug,
      categoryId: categoryId,
      brand: brand,
      countryOfOrigin: countryOfOrigin,
      status: status,
      isVariableProduct: isVariableProduct,
      isNew: isNew,
      singleProductColour: newColour ?? '',
      singleProductSizes: freshSizes,
      mrp: mrp,
      price: price,
      costPrice: costPrice,
      pricingMode: pricingMode,
      sku: '',
      stock: stock,
      lowStockAlert: lowStockAlert,
      stockStatus: stockStatus,
      shortDescription: shortDescription,
      highlights: List<String>.from(highlights),
      fullDescription: fullDescription,
      specifications: specifications.map((e) => SpecPair(key: e.key, value: e.value)).toList(),
      washCare: List<String>.from(washCare),
      packageContents: List<String>.from(packageContents),
      media: <MediaItem>[],
      productVideoUrl: productVideoUrl,
      shippingClass: shippingClass,
      weight: weight,
      length: length,
      width: width,
      height: height,
      packageType: packageType,
      fragile: fragile,
      isFreeDelivery: isFreeDelivery,
      dispatchDays: dispatchDays,
      codEligible: codEligible,
      deliveryNote: deliveryNote,
      warrantyPeriod: warrantyPeriod,
      returnPolicy: returnPolicy,
      serviceBadges: List<String>.from(serviceBadges),
      tags: List<String>.from(tags),
      fabric: fabric,
      pattern: pattern,
      sleeve: sleeve,
      neck: neck,
      fit: fit,
      occasion: occasion,
      season: season,
      colorFamily: newColour ?? '',
      soleMaterial: soleMaterial,
      material: material,
      cardSlots: cardSlots,
      compartments: compartments,
      closureType: closureType,
      coinPocket: coinPocket,
    );
  }

  List<String> validate({required List<ProductFormState> linked}) {
    final errors = <String>[];
    if (name.trim().isEmpty) errors.add('Product Name is required');
    if (categoryId == null) errors.add('Category must be selected');

    final hasAnyPhoto = linked.any((item) => item.media.any((m) => m.url.isNotEmpty || m.bytes != null));
    if (!hasAnyPhoto) errors.add('At least 1 product photo is required');

    final seenSkus = <String>{};
    for (int idx = 0; idx < linked.length; idx++) {
      final item = linked[idx];
      final label = linked.length > 1
          ? (item.singleProductColour.trim().isNotEmpty ? item.singleProductColour.trim() : 'Variant ${idx + 1}')
          : '';
      final prefix = label.isNotEmpty ? '[$label] ' : '';

      if (item.media.any((m) => m.error != null && m.error!.isNotEmpty)) {
        errors.add('${prefix}One or more photos failed to upload — tap Retry or replace');
      }

      if (item.singleProductSizes.isNotEmpty) {
        final missingPriceSizes = item.singleProductSizes
            .where((s) => (double.tryParse(s.price.trim()) ?? 0) <= 0)
            .map((s) => s.size)
            .toList();
        if (missingPriceSizes.length == item.singleProductSizes.length) {
          errors.add('${prefix}Enter a selling price for selected sizes');
        } else if (missingPriceSizes.isNotEmpty) {
          errors.add('${prefix}Enter selling price > ₹0 for size(s): ${missingPriceSizes.join(', ')}');
        }

        for (final s in item.singleProductSizes) {
          final sp = double.tryParse(s.price.trim()) ?? 0;
          final sm = double.tryParse(s.mrp.trim()) ?? 0;
          final st = int.tryParse(s.stock.trim()) ?? 0;
          if (sm > 0 && sp > sm) {
            errors.add('${prefix}Size ${s.size}: Selling Price (₹${sp.round()}) cannot exceed MRP (₹${sm.round()})');
          }
          if (st < 0) {
            errors.add('${prefix}Size ${s.size}: Stock cannot be negative');
          }
          final cleanSku = s.sku.trim().toUpperCase();
          if (cleanSku.isNotEmpty && !seenSkus.add(cleanSku)) {
            errors.add('${prefix}Duplicate SKU detected: ${s.sku.trim()}');
          }
        }
      } else {
        final sp = double.tryParse(item.price.trim()) ?? 0;
        final sm = double.tryParse(item.mrp.trim()) ?? 0;
        final st = int.tryParse(item.stock.trim()) ?? 0;
        if (sp <= 0) {
          errors.add('${prefix}Selling Price (₹) must be greater than 0');
        }
        if (sm > 0 && sp > sm) {
          errors.add('${prefix}Selling Price cannot exceed MRP');
        }
        if (st < 0) {
          errors.add('${prefix}Stock quantity cannot be negative');
        }
        final cleanSku = item.sku.trim().toUpperCase();
        if (cleanSku.isNotEmpty && !seenSkus.add(cleanSku)) {
          errors.add('${prefix}Duplicate SKU detected: ${item.sku.trim()}');
        }
      }
    }
    return errors;
  }

  static int firstErrorSectionIndex(List<String> errors) {
    if (errors.isEmpty) return 0;
    final first = errors.first.toLowerCase();
    if (first.contains('photo') || first.contains('upload')) return 2;
    if (first.contains('price') ||
        first.contains('mrp') ||
        first.contains('stock') ||
        first.contains('sku') ||
        first.contains('size')) {
      return 1;
    }
    return 0;
  }

  static List<ProductFormState> listFromProductJson(Map<String, dynamic> p) =>
      hydrateProductsFromJson(p);

  static Map<String, dynamic> buildApiPayload({
    required ProductFormState root,
    required List<ProductFormState> linkedVariants,
    bool forceDraft = false,
  }) =>
      buildProductApiPayload(
        root: root,
        linkedVariants: linkedVariants,
        forceDraft: forceDraft,
      );

  Map<String, dynamic> toDraftJson() => ProductDraftCodec.toDraftJson(this);

  static ProductFormState fromDraftJson(Map<String, dynamic> m) =>
      ProductDraftCodec.fromDraftJson(m);

  static Future<void> saveLocalDraft(List<ProductFormState> linked) =>
      ProductDraftCodec.saveLocalDraft(linked);

  static Future<List<ProductFormState>?> loadLocalDraft() =>
      ProductDraftCodec.loadLocalDraft();

  static Future<void> clearLocalDraft() => ProductDraftCodec.clearLocalDraft();
}
