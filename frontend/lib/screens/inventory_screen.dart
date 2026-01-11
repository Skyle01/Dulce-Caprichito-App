import 'dart:io';

import 'package:flutter/material.dart';

import '../database/ingredient_db.dart';
import '../models/ingredient.dart';
import '../widgets/ingredient_form.dart';
import 'purchase_history_screen.dart';

enum InventoryFilter { all, expiring, lowStock }

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final List<Ingredient> _allIngredients = [];
  List<Ingredient> _visibleIngredients = [];
  bool _isLoading = false;

  InventoryFilter _selectedFilter = InventoryFilter.all;
  String _searchQuery = '';

  // Umbrales que puedes ajustar si quieres
  static const int _daysToBeExpiring = 3; // días para considerar "por vencer"
  static const double _lowStockThreshold = 5.0; // cantidad para "bajo stock"

  @override
  void initState() {
    super.initState();
    _loadIngredients();
  }

  Future<void> _loadIngredients() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await IngredientDatabase.instance.readAll();
      setState(() {
        _allIngredients
          ..clear()
          ..addAll(data);
      });
      _applyFilters();
    } catch (e) {
      debugPrint('Error al cargar ingredientes: $e');
      setState(() {
        _visibleIngredients = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onFilterChanged(InventoryFilter filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _applyFilters();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value.trim().toLowerCase();
    });
    _applyFilters();
  }

  void _applyFilters() {
    List<Ingredient> filtered = List<Ingredient>.from(_allIngredients);

    // 1) Búsqueda por nombre
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((i) => i.name.toLowerCase().contains(_searchQuery))
          .toList();
    }

    // 2) Filtro por estado de inventario
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    bool isExpiring(Ingredient i) {
      final d = _parseDate(i.expiryDate);
      if (d == null) return false;
      final dd = DateTime(d.year, d.month, d.day);
      final diff = dd.difference(today).inDays;
      return diff <= _daysToBeExpiring; // por vencer o vencido
    }

    bool isLowStock(Ingredient i) {
      return i.quantity <= _lowStockThreshold;
    }

    switch (_selectedFilter) {
      case InventoryFilter.expiring:
        filtered = filtered.where(isExpiring).toList();
        break;
      case InventoryFilter.lowStock:
        filtered = filtered.where(isLowStock).toList();
        break;
      case InventoryFilter.all:
        // nada
        break;
    }

    // 3) Ordenar por fecha de caducidad (más pronto primero)
    filtered.sort((a, b) {
      final da = _parseDate(a.expiryDate);
      final db = _parseDate(b.expiryDate);

      if (da != null && db != null) {
        return da.compareTo(db);
      } else if (da != null) {
        return -1;
      } else if (db != null) {
        return 1;
      }

      // Si no hay fecha de caducidad, ordenamos por nombre
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    setState(() {
      _visibleIngredients = filtered;
    });
  }

  DateTime? _parseDate(String? date) {
    if (date == null || date.isEmpty) return null;
    try {
      // esperamos "YYYY-MM-DD"
      return DateTime.parse(date);
    } catch (_) {
      return null;
    }
  }

  Future<void> _showForm({Ingredient? ingredient}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => IngredientForm(ingredient: ingredient)),
    );

    if (result == true) {
      await _loadIngredients();
    }
  }

  Future<void> _deleteIngredient(Ingredient ingredient) async {
    if (ingredient.id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar ingrediente'),
        content: const Text(
          '¿Seguro que deseas eliminar este ingrediente? Esta acción no se puede deshacer.',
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
        await IngredientDatabase.instance.delete(ingredient.id!);
        await _loadIngredients();
      } catch (e) {
        debugPrint('Error al eliminar ingrediente: $e');
      }
    }
  }

  Widget _buildFilterChip(InventoryFilter filter, String label, IconData icon) {
    final selected = _selectedFilter == filter;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ChoiceChip(
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        avatar: Icon(
          icon,
          size: 18,
          color: selected ? Colors.white : theme.colorScheme.primary,
        ),
        label: Text(label),
        selected: selected,
        onSelected: (_) => _onFilterChanged(filter),
        selectedColor: theme.colorScheme.primary,
        backgroundColor: theme.colorScheme.primary.withOpacity(0.08),
        labelStyle: TextStyle(
          color: selected ? Colors.white : theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _buildIngredientImage(Ingredient ingredient) {
    if (ingredient.imagePath != null && ingredient.imagePath!.isNotEmpty) {
      final file = File(ingredient.imagePath!);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, width: 64, height: 64, fit: BoxFit.cover),
        );
      }
    }

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.kitchen_outlined, color: Colors.pinkAccent),
    );
  }

  List<Widget> _buildBadges(Ingredient ingredient) {
    final List<Widget> badges = [];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = _parseDate(ingredient.expiryDate);

    if (expiry != null) {
      final dd = DateTime(expiry.year, expiry.month, expiry.day);
      final diff = dd.difference(today).inDays;
      if (diff < 0) {
        badges.add(_buildBadge('Vencido', Colors.red));
      } else if (diff <= _daysToBeExpiring) {
        badges.add(_buildBadge('Por vencer', Colors.orange));
      }
    }

    if (ingredient.quantity <= _lowStockThreshold) {
      badges.add(_buildBadge('Bajo stock', Colors.amber));
    }

    return badges;
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'Compras',
            onPressed: () async {
              final result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const PurchaseHistoryScreen(),
                ),
              );

              // Si desde Compras se hizo al menos una compra, recargamos el inventario
              if (result == true) {
                await _loadIngredients();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          // Búsqueda
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar ingrediente...',
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          const SizedBox(height: 8),
          // Filtros
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildFilterChip(
                  InventoryFilter.all,
                  'Todos',
                  Icons.list_rounded,
                ),
                _buildFilterChip(
                  InventoryFilter.expiring,
                  'Por vencer',
                  Icons.priority_high,
                ),
                _buildFilterChip(
                  InventoryFilter.lowStock,
                  'Bajo stock',
                  Icons.warning_amber_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _visibleIngredients.isEmpty
                ? Center(
                    child: Text(
                      'No hay ingredientes para mostrar',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _visibleIngredients.length,
                    itemBuilder: (context, index) {
                      final ingredient = _visibleIngredients[index];
                      final badges = _buildBadges(ingredient);

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showForm(ingredient: ingredient),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildIngredientImage(ingredient),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              ingredient.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Eliminar',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                            onPressed: () =>
                                                _deleteIngredient(ingredient),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Cantidad: ${ingredient.quantity.toStringAsFixed(2)} ${ingredient.unit}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Costo: L ${ingredient.cost.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                      ),
                                      if (ingredient.expiryDate != null &&
                                          ingredient.expiryDate!.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 2.0,
                                          ),
                                          child: Text(
                                            'Vence: ${ingredient.expiryDate}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.colorScheme.onSurface
                                                  .withOpacity(0.6),
                                            ),
                                          ),
                                        ),
                                      if (badges.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6.0,
                                          ),
                                          child: Row(children: badges),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
