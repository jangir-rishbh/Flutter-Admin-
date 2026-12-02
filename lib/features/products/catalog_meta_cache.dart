import '../../core/network/api_client.dart';

class CatalogMetaSnapshot {
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> variables;
  final List<Map<String, dynamic>> attributes;
  final List<Map<String, dynamic>> brands;

  const CatalogMetaSnapshot({
    this.categories = const [],
    this.variables = const [],
    this.attributes = const [],
    this.brands = const [],
  });
}

/// Shared 5-minute TTL in-memory cache for catalog taxonomy & form reference metadata.
/// Makes opening Add/Edit Product and Categories screens instantaneous (0ms).
class CatalogMetaCache {
  CatalogMetaCache._();
  static final CatalogMetaCache instance = CatalogMetaCache._();

  static const _ttl = Duration(minutes: 5);

  CatalogMetaSnapshot? _snapshot;
  DateTime? _fetchedAt;
  Future<CatalogMetaSnapshot>? _inFlight;

  bool get hasFreshData =>
      _snapshot != null &&
      _fetchedAt != null &&
      DateTime.now().difference(_fetchedAt!) < _ttl;

  CatalogMetaSnapshot? get cachedSnapshot => _snapshot;

  void invalidate() {
    _fetchedAt = null;
  }

  Future<CatalogMetaSnapshot> getMeta({bool forceRefresh = false}) async {
    if (!forceRefresh && hasFreshData && _snapshot != null) {
      return _snapshot!;
    }
    if (!forceRefresh && _inFlight != null) {
      return _inFlight!;
    }

    _inFlight = () async {
      Future<List<Map<String, dynamic>>> fetchList(String path) async {
        try {
          final res = await ApiClient.instance.dio.get(path);
          final j = ApiClient.unwrapMap(res);
          return ((j['data'] as List?) ?? [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        } catch (_) {
          return const [];
        }
      }

      final results = await Future.wait([
        fetchList('/admin/categories'),
        fetchList('/admin/variables'),
        fetchList('/admin/attributes'),
        fetchList('/admin/brands'),
      ]);

      final snap = CatalogMetaSnapshot(
        categories: results[0].isNotEmpty ? results[0] : (_snapshot?.categories ?? const []),
        variables: results[1].isNotEmpty ? results[1] : (_snapshot?.variables ?? const []),
        attributes: results[2].isNotEmpty ? results[2] : (_snapshot?.attributes ?? const []),
        brands: results[3].isNotEmpty ? results[3] : (_snapshot?.brands ?? const []),
      );
      _snapshot = snap;
      _fetchedAt = DateTime.now();
      return snap;
    }();

    try {
      return await _inFlight!;
    } finally {
      _inFlight = null;
    }
  }
}
