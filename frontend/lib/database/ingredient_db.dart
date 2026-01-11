// lib/database/ingredient_db.dart
import 'dart:convert';
import '../models/ingredient.dart';
import '../services/http_helper.dart';

class IngredientDatabase {
  IngredientDatabase._init();
  static final IngredientDatabase instance = IngredientDatabase._init();

  Future<List<Ingredient>> readAll() async {
    try {
      final response = await HttpHelper.get('/ingredients');

      print('GET /ingredients -> status: ${response.statusCode}');
      print('GET /ingredients -> body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;

        return data
            .map((item) => Ingredient.fromMap(item as Map<String, dynamic>))
            .toList();
      } else {
        // Aquí NO tiramos la app, solo devolvemos lista vacía
        return [];
      }
    } catch (e) {
      print('Error en readAll (ingredients): $e');
      // Fallback para que la pantalla no se caiga
      return [];
    }
  }

  Future<Ingredient> create(Ingredient ingredient) async {
    // Mandamos todo menos el id (lo genera MySQL)
    final Map<String, dynamic> payload = ingredient.toMap();
    payload.remove('id');

    final response = await HttpHelper.post('/ingredients', jsonEncode(payload));

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Error al crear ingrediente (${response.statusCode})');
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    return Ingredient.fromMap(data);
  }

  Future<int> update(Ingredient ingredient) async {
    if (ingredient.id == null) {
      throw Exception('El ingrediente no tiene id para actualizar');
    }

    final Map<String, dynamic> payload = ingredient.toMap();
    payload.remove('id');

    final response = await HttpHelper.put(
      '/ingredients/${ingredient.id}',
      jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar ingrediente (${response.statusCode})',
      );
    }

    // El valor de retorno no se usa en las pantallas,
    // solo mantenemos la firma similar a la de sqflite.
    return 1;
  }

  Future<int> delete(int id) async {
    final response = await HttpHelper.delete('/ingredients/$id');

    if (response.statusCode != 200) {
      throw Exception('Error al eliminar ingrediente (${response.statusCode})');
    }

    return 1;
  }
}
