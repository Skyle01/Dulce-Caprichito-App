import 'ingredient_purchase.dart';

class PurchaseHistoryResponse {
  final List<IngredientPurchase> purchases;
  final double totalSpent;

  PurchaseHistoryResponse({required this.purchases, required this.totalSpent});

  factory PurchaseHistoryResponse.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    final list = (json['purchases'] as List<dynamic>? ?? [])
        .map((e) => IngredientPurchase.fromJson(e as Map<String, dynamic>))
        .toList();

    return PurchaseHistoryResponse(
      purchases: list,
      totalSpent: _toDouble(json['totalSpent']),
    );
  }
}
