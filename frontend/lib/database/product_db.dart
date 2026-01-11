import 'dart:convert';

import '../models/product.dart';
import '../models/product_recipe.dart';
import '../services/http_helper.dart';

class ProductDatabase {
  ProductDatabase._privateConstructor();
  static final ProductDatabase instance = ProductDatabase._privateConstructor();

  // ================== PRODUCTS ==================

  Future<List<Product>> readAll() async {
    final response = await HttpHelper.get('/products');

    if (response.statusCode != 200) {
      throw Exception('Error al obtener productos (${response.statusCode})');
    }

    final List<dynamic> data = json.decode(response.body) as List<dynamic>;
    return data
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Product> create(Product product) async {
    final response = await HttpHelper.post(
      '/products',
      jsonEncode(product.toJson()),
    );

    if (response.statusCode != 201) {
      throw Exception(
        'Error al crear producto (${response.statusCode}): ${response.body}',
      );
    }

    final Map<String, dynamic> data =
        json.decode(response.body) as Map<String, dynamic>;
    return Product.fromJson(data);
  }

  Future<Product> update(Product product) async {
    if (product.id == null) {
      throw Exception('Producto sin id');
    }

    final response = await HttpHelper.put(
      '/products/${product.id}',
      jsonEncode(product.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar producto (${response.statusCode}): ${response.body}',
      );
    }

    final Map<String, dynamic> data =
        json.decode(response.body) as Map<String, dynamic>;
    return Product.fromJson(data);
  }

  Future<void> delete(int id) async {
    final response = await HttpHelper.delete('/products/$id');

    if (response.statusCode != 200) {
      throw Exception(
        'Error al eliminar producto (${response.statusCode}): ${response.body}',
      );
    }
  }

  // ================== RECIPES ==================

  Future<List<ProductRecipe>> readRecipes(int productId) async {
    final response = await HttpHelper.get('/products/$productId/recipes');

    if (response.statusCode != 200) {
      throw Exception(
        'Error al obtener recetas (${response.statusCode}): ${response.body}',
      );
    }

    final List<dynamic> data = json.decode(response.body) as List<dynamic>;
    return data
        .map((e) => ProductRecipe.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Guarda la receta COMPLETA de un producto.
  /// Envía un PUT con { recipes: [ { ingredient_id, size, quantity }, ... ] }
  Future<List<ProductRecipe>> saveRecipes(
    int productId,
    List<ProductRecipe> recipes,
  ) async {
    final payload = {
      'recipes': recipes
          .map(
            (r) => {
              'ingredient_id': r.ingredientId,
              'size': r.size,
              'quantity': r.quantity,
            },
          )
          .toList(),
    };

    final response = await HttpHelper.put(
      '/products/$productId/recipes',
      jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al guardar recetas (${response.statusCode}): ${response.body}',
      );
    }

    final List<dynamic> data = json.decode(response.body) as List<dynamic>;
    return data
        .map((e) => ProductRecipe.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
