import 'dart:typed_data';

enum ProductFormStep { category, media, details }

enum GarmentPresetType { kurta, shirt, jeans, saree, kids, footwear, general }

GarmentPresetType detectGarmentPreset(
  String departmentName,
  String groupName,
  String leafName,
) {
  final combined = '$departmentName $groupName $leafName'.toLowerCase();
  if (combined.contains('footwear') ||
      combined.contains('shoe') ||
      combined.contains('sneaker') ||
      combined.contains('sandal') ||
      combined.contains('jutti') ||
      combined.contains('loafer') ||
      combined.contains('boot') ||
      combined.contains('slipper')) {
    return GarmentPresetType.footwear;
  }
  if (combined.contains('kids') ||
      combined.contains('infant') ||
      combined.contains('toddler') ||
      combined.contains('boy') ||
      combined.contains('girl') ||
      combined.contains('baby')) {
    return GarmentPresetType.kids;
  }
  if (combined.contains('saree') ||
      combined.contains('lehenga') ||
      combined.contains('shawl') ||
      combined.contains('dupatta') ||
      combined.contains('unstitched') ||
      combined.contains('dress material')) {
    return GarmentPresetType.saree;
  }
  if (combined.contains('jeans') ||
      combined.contains('trouser') ||
      combined.contains('pants') ||
      combined.contains('cargos') ||
      combined.contains('chinos') ||
      combined.contains('track pants') ||
      combined.contains('bottomwear') ||
      combined.contains('palazzo') ||
      combined.contains('legging')) {
    return GarmentPresetType.jeans;
  }
  if (combined.contains('kurta') ||
      combined.contains('kurti') ||
      combined.contains('anarkali') ||
      combined.contains('sherwani') ||
      combined.contains('nehru') ||
      combined.contains('ethnic')) {
    return GarmentPresetType.kurta;
  }
  if (combined.contains('t-shirt') ||
      combined.contains('polo') ||
      combined.contains('shirt') ||
      combined.contains('top') ||
      combined.contains('blouse') ||
      combined.contains('jacket') ||
      combined.contains('hoodie') ||
      combined.contains('sweater') ||
      combined.contains('sweatshirt') ||
      combined.contains('topwear')) {
    return GarmentPresetType.shirt;
  }
  return GarmentPresetType.general;
}

List<String> defaultSizesForPreset(GarmentPresetType preset) {
  switch (preset) {
    case GarmentPresetType.footwear:
      return ['UK 6', 'UK 7', 'UK 8', 'UK 9', 'UK 10', 'UK 11'];
    case GarmentPresetType.jeans:
      return ['28', '30', '32', '34', '36', '38'];
    case GarmentPresetType.kids:
      return ['2-3 Y', '4-5 Y', '6-7 Y', '8-9 Y', '10-11 Y', '12-13 Y'];
    case GarmentPresetType.saree:
      return ['Free Size'];
    case GarmentPresetType.kurta:
    case GarmentPresetType.shirt:
    case GarmentPresetType.general:
      return ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL'];
  }
}

List<String> measurementColumnsForPreset(GarmentPresetType preset) {
  switch (preset) {
    case GarmentPresetType.shirt:
    case GarmentPresetType.kurta:
      return ['Chest (in)', 'Shoulder (in)', 'Length (in)'];
    case GarmentPresetType.jeans:
      return ['Waist (in)', 'Inseam (in)', 'Outseam (in)'];
    case GarmentPresetType.footwear:
      return ['UK Size', 'Foot Length (cm)'];
    case GarmentPresetType.kids:
      return ['Chest (in)', 'Length (in)', 'Age Group'];
    case GarmentPresetType.saree:
      return ['Length (m)', 'Blouse Piece'];
    case GarmentPresetType.general:
      return ['Chest / Width', 'Length'];
  }
}

String productSlugify(String value) {
  return value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
      .replaceAll(RegExp(r'\s+'), '-')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

String generateProductSku(String name, String brand) {
  final prefixRaw = (brand.isNotEmpty ? brand : (name.isNotEmpty ? name : 'MB'))
      .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
      .toUpperCase();
  final prefix = prefixRaw.length >= 3
      ? prefixRaw.substring(0, 3)
      : prefixRaw.padRight(3, 'X');
  final namePartRaw = (name.isNotEmpty ? name : 'PRD')
      .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
      .toUpperCase();
  final namePart = namePartRaw.length >= 3
      ? namePartRaw.substring(0, 3)
      : namePartRaw.padRight(3, 'P');
  final rand = (DateTime.now().millisecondsSinceEpoch % 9000 + 1000).toString();
  return '$prefix-$namePart-$rand';
}

int computeDiscountPercent(String mrpStr, String priceStr) {
  final mrp = double.tryParse(mrpStr.trim()) ?? 0;
  final price = double.tryParse(priceStr.trim()) ?? 0;
  if (mrp > price && price > 0) {
    return (((mrp - price) / mrp) * 100).round();
  }
  return 0;
}

class MediaItem {
  final String id;
  final String url;
  final Uint8List? bytes;
  final String? filename;
  final bool isMain;
  final bool uploading;
  final String? error;
  final double uploadProgress;
  final int? originalSizeBytes;
  final int? compressedSizeBytes;
  final int? width;
  final int? height;
  final String? ratioLabel;
  final String? sha256;
  final List<String> warnings;

  const MediaItem({
    required this.id,
    required this.url,
    this.bytes,
    this.filename,
    this.isMain = false,
    this.uploading = false,
    this.error,
    this.uploadProgress = 0.0,
    this.originalSizeBytes,
    this.compressedSizeBytes,
    this.width,
    this.height,
    this.ratioLabel,
    this.sha256,
    this.warnings = const [],
  });

  MediaItem copyWith({
    String? id,
    String? url,
    Uint8List? bytes,
    String? filename,
    bool? isMain,
    bool? uploading,
    String? error,
    double? uploadProgress,
    int? originalSizeBytes,
    int? compressedSizeBytes,
    int? width,
    int? height,
    String? ratioLabel,
    String? sha256,
    List<String>? warnings,
  }) {
    return MediaItem(
      id: id ?? this.id,
      url: url ?? this.url,
      bytes: bytes ?? this.bytes,
      filename: filename ?? this.filename,
      isMain: isMain ?? this.isMain,
      uploading: uploading ?? this.uploading,
      error: error,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      originalSizeBytes: originalSizeBytes ?? this.originalSizeBytes,
      compressedSizeBytes: compressedSizeBytes ?? this.compressedSizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      ratioLabel: ratioLabel ?? this.ratioLabel,
      sha256: sha256 ?? this.sha256,
      warnings: warnings ?? this.warnings,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'isMain': isMain,
      };

  factory MediaItem.fromJson(Map<String, dynamic> m) => MediaItem(
        id: (m['id'] ?? 'media-${DateTime.now().microsecondsSinceEpoch}').toString(),
        url: (m['url'] ?? '').toString(),
        isMain: m['isMain'] == true,
      );
}

class SingleProductSizeRow {
  String size;
  String sku;
  String mrp;
  String price;
  String costPrice;
  String stock;
  String lowStock;
  Map<String, String> measurements;

  SingleProductSizeRow({
    required this.size,
    this.sku = '',
    this.mrp = '',
    this.price = '',
    this.costPrice = '',
    this.stock = '25',
    this.lowStock = '5',
    Map<String, String>? measurements,
  }) : measurements = measurements ?? {};

  SingleProductSizeRow copy() => SingleProductSizeRow(
        size: size,
        sku: sku,
        mrp: mrp,
        price: price,
        costPrice: costPrice,
        stock: stock,
        lowStock: lowStock,
        measurements: Map<String, String>.from(measurements),
      );

  Map<String, dynamic> toJson() => {
        'size': size,
        'sku': sku,
        'mrp': mrp,
        'price': price,
        'costPrice': costPrice,
        'stock': stock,
        'lowStock': lowStock,
        'measurements': measurements,
      };

  factory SingleProductSizeRow.fromJson(Map<String, dynamic> m) => SingleProductSizeRow(
        size: (m['size'] ?? '').toString(),
        sku: (m['sku'] ?? '').toString(),
        mrp: (m['mrp'] ?? '').toString(),
        price: (m['price'] ?? '').toString(),
        costPrice: (m['costPrice'] ?? '').toString(),
        stock: (m['stock'] ?? '0').toString(),
        lowStock: (m['lowStock'] ?? '5').toString(),
        measurements: m['measurements'] is Map
            ? Map<String, String>.from(
                (m['measurements'] as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
              )
            : {},
      );
}

class SpecPair {
  String key;
  String value;
  SpecPair({this.key = '', this.value = ''});

  Map<String, dynamic> toJson() => {'key': key, 'value': value};
  factory SpecPair.fromJson(Map<String, dynamic> m) =>
      SpecPair(key: (m['key'] ?? '').toString(), value: (m['value'] ?? '').toString());
}
