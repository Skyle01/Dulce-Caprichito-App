class Product {
  final int? id;
  final String name;
  final String? description;
  final double basePrice;

  Product({
    this.id,
    required this.name,
    this.description,
    required this.basePrice,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int?,
      name: (json['name'] ?? '') as String,
      description: json['description'] as String?,
      basePrice: (json['base_price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'description': description, 'base_price': basePrice};
  }
}
