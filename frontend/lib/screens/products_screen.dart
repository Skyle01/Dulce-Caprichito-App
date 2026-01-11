import 'package:flutter/material.dart';

import '../database/product_db.dart';
import '../models/product.dart';
import '../widgets/product_form.dart';
import 'product_recipes_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final List<Product> _products = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await ProductDatabase.instance.readAll();
      setState(() {
        _products
          ..clear()
          ..addAll(data);
      });
    } catch (e) {
      debugPrint('Error al cargar productos: $e');
      setState(() {
        _products.clear();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showForm({Product? product}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProductForm(product: product)),
    );

    if (result == true) {
      await _loadProducts();
    }
  }

  void _goToRecipes(Product product) {
    if (product.id == null) return;

    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => ProductRecipesScreen(product: product),
          ),
        )
        .then((_) {
          // Si quisieras recargar algo después, lo puedes hacer aquí.
        });
  }

  Future<void> _deleteProduct(Product product) async {
    if (product.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: const Text(
          '¿Seguro que deseas eliminar este producto? Se eliminarán también sus recetas asociadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ProductDatabase.instance.delete(product.id!);
        await _loadProducts();
      } catch (e) {
        debugPrint('Error al eliminar producto: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Productos')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? Center(
              child: Text(
                'No hay productos registrados.\n\nCrea tu catálogo para enlazarlo a los pedidos.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            )
          : ListView.builder(
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ListTile(
                    title: Text(
                      product.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (product.description != null &&
                            product.description!.isNotEmpty)
                          Text(
                            product.description!,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.75,
                              ),
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          'Precio base: L ${product.basePrice.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _showForm(product: product),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar receta',
                          icon: const Icon(Icons.restaurant_menu),
                          onPressed: () => _goToRecipes(product),
                        ),
                        IconButton(
                          tooltip: 'Eliminar producto',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteProduct(product),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
