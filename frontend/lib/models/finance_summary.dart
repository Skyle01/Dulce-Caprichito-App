class FinanceSummary {
  final double totalRevenue;
  final double totalPending;
  final double totalCost;
  final double totalProfit;
  final int totalOrders;
  final double inventoryValue;

  FinanceSummary({
    required this.totalRevenue,
    required this.totalPending,
    required this.totalCost,
    required this.totalProfit,
    required this.totalOrders,
    required this.inventoryValue,
  });

  factory FinanceSummary.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    return FinanceSummary(
      totalRevenue: _toDouble(json['totalRevenue']),
      totalPending: _toDouble(json['totalPending']),
      totalCost: _toDouble(json['totalCost']),
      totalProfit: _toDouble(json['totalProfit']),
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      inventoryValue: _toDouble(json['inventoryValue']),
    );
  }
}
