class IngredientPurchase {
  final int id;
  final int ingredientId;
  final String ingredientName;
  final String unit;
  final double quantity;
  final double unitPrice;
  final double totalCost;
  final DateTime purchaseDate;

  IngredientPurchase({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.totalCost,
    required this.purchaseDate,
  });

  factory IngredientPurchase.fromJson(Map<String, dynamic> json) {
    double _toDouble(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    DateTime _parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is String) {
        // p.ej. "2025-12-09T00:00:00.000Z" o "2025-12-09"
        try {
          return DateTime.parse(v);
        } catch (_) {}
      }
      return DateTime.now();
    }

    return IngredientPurchase(
      id: (json['id'] as num).toInt(),
      ingredientId: (json['ingredientId'] as num).toInt(),
      ingredientName: (json['ingredientName'] ?? '') as String,
      unit: (json['unit'] ?? '') as String,
      quantity: _toDouble(json['quantity']),
      unitPrice: _toDouble(json['unitPrice']),
      totalCost: _toDouble(json['totalCost']),
      purchaseDate: _parseDate(json['purchaseDate']),
    );
  }
}
