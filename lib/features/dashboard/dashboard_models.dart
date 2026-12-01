class DashboardSummary {
  final int productCount;
  final int orderCount;
  final double totalRevenue;
  final int variableCount;
  final int userCount;
  final int lowStockCount;
  final bool cached;
  final double responseTimeMs;
  final List<Map<String, dynamic>> recentOrders;

  const DashboardSummary({
    required this.productCount,
    required this.orderCount,
    required this.totalRevenue,
    required this.variableCount,
    required this.userCount,
    required this.lowStockCount,
    required this.cached,
    required this.responseTimeMs,
    required this.recentOrders,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> root) {
    final data = (root['data'] as Map<String, dynamic>?) ?? root;
    final rawOrders = (data['recentOrders'] as List?) ?? [];
    return DashboardSummary(
      productCount: (data['productCount'] as num?)?.toInt() ?? 0,
      orderCount: (data['orderCount'] as num?)?.toInt() ?? 0,
      totalRevenue: (data['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      variableCount: (data['variableCount'] as num?)?.toInt() ?? 0,
      userCount: (data['userCount'] as num?)?.toInt() ?? 0,
      lowStockCount: (data['lowStockCount'] as num?)?.toInt() ?? 0,
      cached: root['cached'] == true,
      responseTimeMs: (root['responseTimeMs'] as num?)?.toDouble() ?? 0.0,
      recentOrders: rawOrders.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }
}
