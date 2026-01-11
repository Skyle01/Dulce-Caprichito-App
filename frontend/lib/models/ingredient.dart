class Ingredient {
  final int? id;
  final String name;
  final double quantity;
  final String unit;
  final String? purchaseDate;
  final String? expiryDate;
  final double cost;
  final String? imagePath;

  Ingredient({
    this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    this.purchaseDate,
    this.expiryDate,
    required this.cost,
    this.imagePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'purchaseDate': purchaseDate,
      'expiryDate': expiryDate,
      'cost': cost,
      'imagePath': imagePath,
    };
  }

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    String? parseDate(dynamic value) {
      if (value == null) return null;
      final s = value.toString();
      if (s.isEmpty) return null;
      // Si viene "2025-12-08T00:00:00.000Z" -> "2025-12-08"
      return s.split('T').first;
    }

    return Ingredient(
      id: map['id'] as int?,
      name: (map['name'] ?? '') as String,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: (map['unit'] ?? '') as String,
      purchaseDate: parseDate(map['purchaseDate']),
      expiryDate: parseDate(map['expiryDate']),
      cost: (map['cost'] as num?)?.toDouble() ?? 0.0,
      imagePath: map['imagePath'] as String?,
    );
  }
}
