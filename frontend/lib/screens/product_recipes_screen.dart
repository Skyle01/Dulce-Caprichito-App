import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../database/product_db.dart';
import '../database/ingredient_db.dart';
import '../models/product.dart';
import '../models/product_recipe.dart';
import '../models/ingredient.dart';

class ProductRecipesScreen extends StatefulWidget {
  final Product product;

  const ProductRecipesScreen({super.key, required this.product});

  @override
  State<ProductRecipesScreen> createState() => _ProductRecipesScreenState();
}

class _ProductRecipesScreenState extends State<ProductRecipesScreen> {
  bool _isLoading = false;
  List<Ingredient> _ingredients = [];
  List<ProductRecipe> _recipes = [];

  final List<String> _sizes = ['Pequeño', 'Mediano', 'Grande'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final ingredients = await IngredientDatabase.instance.readAll();
      final recipes = await ProductDatabase.instance.readRecipes(
        widget.product.id!,
      );

      setState(() {
        _ingredients = ingredients;
        _recipes = recipes;
      });
    } catch (e) {
      debugPrint('Error al cargar recetas del producto: $e');
      setState(() {
        _recipes = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _addEmptyRow() {
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero debes registrar ingredientes en el inventario.',
          ),
        ),
      );
      return;
    }

    final first = _ingredients.first;
    setState(() {
      _recipes.add(
        ProductRecipe(
          id: null,
          productId: widget.product.id!,
          ingredientId: first.id!,
          ingredientName: first.name,
          size: 'Mediano',
          quantity: 0.0,
        ),
      );
    });
  }

  void _removeRow(int index) {
    setState(() {
      _recipes.removeAt(index);
    });
  }

  Future<void> _save() async {
    if (widget.product.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero guarda el producto antes de configurar la receta.',
          ),
        ),
      );
      return;
    }

    final validRecipes = _recipes.where((r) {
      return r.ingredientId != 0 && r.size.isNotEmpty && r.quantity > 0;
    }).toList();

    if (validRecipes.isEmpty) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sin receta'),
          content: const Text(
            'No hay filas válidas de receta. Esto eliminará cualquier receta anterior del producto.\n\n¿Quieres continuar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Sí, continuar'),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final updated = await ProductDatabase.instance.saveRecipes(
        widget.product.id!,
        validRecipes,
      );

      setState(() {
        _recipes = updated;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receta guardada correctamente.')),
      );
    } catch (e) {
      debugPrint('Error al guardar recetas: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al guardar la receta. Intenta de nuevo.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('Receta: ${widget.product.name}')),
      body: SafeArea(
        child: _isLoading && _recipes.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      'Define qué ingredientes y en qué cantidad se usan para cada tamaño del producto.',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _recipes.isEmpty
                        ? Center(
                            child: Text(
                              'No hay ingredientes en la receta.\n\nToca el botón "+" para añadir uno.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.onSurface.withOpacity(
                                  0.6,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            itemCount: _recipes.length,
                            itemBuilder: (context, index) {
                              final r = _recipes[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    children: [
                                      // Fila 1: Ingrediente + borrar
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: DropdownButtonFormField<int>(
                                              value: r.ingredientId,
                                              decoration: const InputDecoration(
                                                labelText: 'Ingrediente',
                                              ),
                                              items: _ingredients
                                                  .map(
                                                    (ing) =>
                                                        DropdownMenuItem<int>(
                                                          value: ing.id,
                                                          child: Text(ing.name),
                                                        ),
                                                  )
                                                  .toList(),
                                              onChanged: (value) {
                                                if (value == null) return;
                                                final ing = _ingredients
                                                    .firstWhere(
                                                      (i) => i.id == value,
                                                    );
                                                setState(() {
                                                  r.ingredientId = value;
                                                  r.ingredientName = ing.name;
                                                });
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            onPressed: () => _removeRow(index),
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 20,
                                            ),
                                            color: Colors.redAccent,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      // Fila 2: Tamaño + Cantidad
                                      Row(
                                        children: [
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<String>(
                                                  value: _sizes.contains(r.size)
                                                      ? r.size
                                                      : _sizes.first,
                                                  decoration:
                                                      const InputDecoration(
                                                        labelText: 'Tamaño',
                                                      ),
                                                  items: _sizes
                                                      .map(
                                                        (s) =>
                                                            DropdownMenuItem<
                                                              String
                                                            >(
                                                              value: s,
                                                              child: Text(s),
                                                            ),
                                                      )
                                                      .toList(),
                                                  onChanged: (value) {
                                                    if (value == null) return;
                                                    setState(() {
                                                      r.size = value;
                                                    });
                                                  },
                                                ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: TextFormField(
                                              initialValue: r.quantity == 0.0
                                                  ? ''
                                                  : r.quantity.toStringAsFixed(
                                                      2,
                                                    ),
                                              decoration: const InputDecoration(
                                                labelText: 'Cantidad',
                                              ),
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter.allow(
                                                  RegExp(r'[0-9.,]'),
                                                ),
                                              ],
                                              onChanged: (value) {
                                                final text = value.replaceAll(
                                                  ',',
                                                  '.',
                                                );
                                                final q = double.tryParse(text);
                                                setState(() {
                                                  r.quantity = q ?? 0.0;
                                                });
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _addEmptyRow,
                            icon: const Icon(Icons.add),
                            label: const Text('Agregar ingrediente'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _save,
                            icon: const Icon(Icons.save),
                            label: const Text('Guardar receta'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
