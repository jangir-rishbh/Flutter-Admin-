import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../core/network/api_client.dart';

class ProductListResult {
  final List<Map<String, dynamic>> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final Map<String, int>? summary;

  const ProductListResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    this.summary,
  });
}

class ProductsRepository {
  ProductsRepository._();
  static final ProductsRepository instance = ProductsRepository._();

  Map<String, dynamic>? _cachedCloudSig;
  DateTime? _sigFetchedAt;
  Future<Map<String, dynamic>?>? _sigInFlight;

  /// Pre-warms Cloudinary upload signature in background (valid ~40 mins on client).
  Future<void> warmSignature() async {
    await _getCloudinarySignature();
  }

  Future<Map<String, dynamic>?> _getCloudinarySignature() async {
    final now = DateTime.now();
    if (_cachedCloudSig != null &&
        _sigFetchedAt != null &&
        now.difference(_sigFetchedAt!).inMinutes < 40) {
      return _cachedCloudSig;
    }
    if (_sigInFlight != null) return _sigInFlight;

    _sigInFlight = () async {
      try {
        final sigRes = await ApiClient.instance.dio.post(
          '/admin/upload/signature/',
          data: {'folder': 'mababa-catalog/products'},
        );
        if (sigRes.statusCode == 200 && sigRes.data is Map && sigRes.data['success'] == true) {
          _cachedCloudSig = Map<String, dynamic>.from(sigRes.data['data'] as Map);
          _sigFetchedAt = DateTime.now();
          return _cachedCloudSig;
        }
      } catch (_) {}
      return null;
    }();

    try {
      return await _sigInFlight;
    } finally {
      _sigInFlight = null;
    }
  }

  Future<ProductListResult> fetchProducts({
    int page = 1,
    int limit = 7,
    int? categoryId,
    String? search,
    String? status,
    String? brand,
    String? sort,
    bool lowStockOnly = false,
    bool refresh = false,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'limit': limit,
      if (categoryId != null) 'categoryId': categoryId,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
      if (brand != null && brand.trim().isNotEmpty) 'brand': brand.trim(),
      if (sort != null && sort.isNotEmpty) 'sort': sort,
      if (lowStockOnly) 'lowStock': 'true',
      if (refresh) 'refresh': 'true',
    };
    final res = await ApiClient.instance.dio.get('/admin/products', queryParameters: query);
    final json = ApiClient.unwrapMap(res);

    final rawList = (json['data'] as List?) ?? [];
    final items = rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    final pag = json['pagination'] as Map<String, dynamic>? ?? {};
    final sum = json['summary'] as Map<String, dynamic>?;

    return ProductListResult(
      items: items,
      page: (pag['page'] as num?)?.toInt() ?? page,
      limit: (pag['limit'] as num?)?.toInt() ?? limit,
      total: (pag['total'] as num?)?.toInt() ?? items.length,
      totalPages: (pag['totalPages'] as num?)?.toInt() ?? 1,
      summary: sum == null
          ? null
          : {
              'total': (sum['total'] as num?)?.toInt() ?? 0,
              'active': (sum['active'] as num?)?.toInt() ?? 0,
              'drafts': (sum['drafts'] as num?)?.toInt() ?? 0,
              'lowStock': (sum['lowStock'] as num?)?.toInt() ?? 0,
            },
    );
  }

  Future<Map<String, dynamic>> fetchProductById(int id) async {
    final res = await ApiClient.instance.dio.get('/admin/products/$id');
    final json = ApiClient.unwrapMap(res);
    return Map<String, dynamic>.from((json['data'] as Map?) ?? {});
  }

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> payload) async {
    final res = await ApiClient.instance.dio.post('/admin/products', data: payload);
    final json = ApiClient.unwrapMap(res);
    return Map<String, dynamic>.from((json['data'] as Map?) ?? {});
  }

  Future<Map<String, dynamic>> updateProduct(int id, Map<String, dynamic> payload) async {
    final res = await ApiClient.instance.dio.put('/admin/products/$id', data: payload);
    final json = ApiClient.unwrapMap(res);
    return Map<String, dynamic>.from((json['data'] as Map?) ?? {});
  }

  Future<void> deleteProduct(int id) async {
    final res = await ApiClient.instance.dio.delete('/admin/products/$id');
    ApiClient.unwrapMap(res);
  }

  Future<void> bulkDelete(List<int> ids) async {
    final res = await ApiClient.instance.dio.delete('/admin/products/bulk', data: {'ids': ids});
    ApiClient.unwrapMap(res);
  }

  /// Uploads image bytes directly to Cloudinary using a cached signature (with retry + backend fallback).
  Future<String> uploadImageBytes(
    Uint8List bytes,
    String filename, {
    void Function(double progress)? onProgress,
    int maxRetries = 1,
  }) async {
    Object? lastErr;
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final d = await _getCloudinarySignature();
        if (d != null) {
          final form = FormData.fromMap({
            'file': MultipartFile.fromBytes(bytes, filename: filename),
            'api_key': d['apiKey'],
            'timestamp': d['timestamp'].toString(),
            'signature': d['signature'],
            'folder': d['folder'],
          });
          final cloudRes = await Dio().post(
            d['uploadUrl'].toString(),
            data: form,
            onSendProgress: (sent, total) {
              if (onProgress != null && total > 0) {
                onProgress((sent / total).clamp(0.0, 0.99));
              }
            },
          );
          if (cloudRes.statusCode == 200 && cloudRes.data is Map) {
            final url = (cloudRes.data['secure_url'] ?? cloudRes.data['url'])?.toString();
            if (url != null && url.isNotEmpty) {
              onProgress?.call(1.0);
              return url;
            }
          }
        }
      } catch (e) {
        lastErr = e;
        if (attempt < maxRetries) {
          _cachedCloudSig = null;
          continue;
        }
      }
    }

    try {
      final form = FormData.fromMap({
        'image': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final res = await ApiClient.instance.dio.post(
        '/admin/upload',
        data: form,
        onSendProgress: (sent, total) {
          if (onProgress != null && total > 0) {
            onProgress((sent / total).clamp(0.0, 0.99));
          }
        },
      );
      final json = ApiClient.unwrapMap(res);
      final url = (json['url'] ?? json['imageUrl'] ?? json['data']?['url'] ?? '').toString();
      if (url.isNotEmpty) {
        onProgress?.call(1.0);
        return url;
      }
    } catch (e) {
      lastErr = e;
    }
    throw ApiException('Failed to upload image ($lastErr).');
  }
}
