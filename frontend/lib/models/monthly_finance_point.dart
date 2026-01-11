class MonthlyFinancePoint {
  final String month; // "2025-12"
  final double revenue;
  final double cost;
  final double profit;
  final int ordersCount;

  MonthlyFinancePoint({
    required this.month,
    required this.revenue,
    required this.cost,
    required this.profit,
    required this.ordersCount,
  });

  factory MonthlyFinancePoint.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    return MonthlyFinancePoint(
      month: (json['month'] ?? '') as String,
      revenue: _toDouble(json['revenue']),
      cost: _toDouble(json['cost']),
      profit: _toDouble(json['profit']),
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
    );
  }
}
