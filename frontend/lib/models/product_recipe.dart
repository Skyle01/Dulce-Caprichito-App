class ProductRecipe {
  final int? id;
  final int productId;
  int ingredientId;
  String ingredientName;
  String size; // 'Pequeño' | 'Mediano' | 'Grande'
  double quantity;

  ProductRecipe({
    this.id,
    required this.productId,
    required this.ingredientId,
    required this.ingredientName,
    required this.size,
    required this.quantity,
  });

  factory ProductRecipe.fromJson(Map<String, dynamic> json) {
    return ProductRecipe(
      id: json['id'] as int?,
      productId: json['product_id'] as int,
      ingredientId: json['ingredient_id'] as int,
      ingredientName: (json['ingredient_name'] ?? '') as String,
      size: (json['size'] ?? '') as String,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
