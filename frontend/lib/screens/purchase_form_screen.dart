import 'package:flutter/material.dart';

import '../database/ingredient_db.dart';
import '../database/purchase_db.dart';
import '../models/ingredient.dart';

class PurchaseFormScreen extends StatefulWidget {
  const PurchaseFormScreen({super.key});

  @override
  State<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends State<PurchaseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _unitPriceController = TextEditingController();

  List<Ingredient> _ingredients = [];
  Ingredient? _selectedIngredient;
  DateTime _selectedDate = DateTime.now();
  bool _loadingIngredients = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadIngredients();
  }

  Future<void> _loadIngredients() async {
    setState(() {
      _loadingIngredients = true;
    });
    try {
      final data = await IngredientDatabase.instance.readAll();
      setState(() {
        _ingredients = data;
        if (_ingredients.isNotEmpty) {
          _selectedIngredient = _ingredients.first;
        }
      });
    } catch (e) {
      debugPrint('Error al cargar ingredientes: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al cargar la lista de ingredientes.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loadingIngredients = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _unitPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedIngredient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un ingrediente.')),
      );
      return;
    }

    final quantity = double.parse(_quantityController.text.trim());
    final unitPrice = double.parse(_unitPriceController.text.trim());

    setState(() {
      _saving = true;
    });

    try {
      await PurchaseDatabase.instance.createPurchase(
        ingredientId: _selectedIngredient!.id!,
        quantity: quantity,
        unitPrice: unitPrice,
        purchaseDate: _selectedDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compra registrada y stock actualizado.')),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Error al guardar compra: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al registrar la compra: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar compra')),
      body: _loadingIngredients
          ? const Center(child: CircularProgressIndicator())
          : _ingredients.isEmpty
          ? Center(
              child: Text(
                'No hay ingredientes en el inventario.\n\n'
                'Primero registra ingredientes para poder comprar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    DropdownButtonFormField<Ingredient>(
                      value: _selectedIngredient,
                      decoration: const InputDecoration(
                        labelText: 'Ingrediente',
                        border: OutlineInputBorder(),
                      ),
                      items: _ingredients
                          .map(
                            (ing) => DropdownMenuItem<Ingredient>(
                              value: ing,
                              child: Text(ing.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedIngredient = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_selectedIngredient != null)
                      Text(
                        'Unidad de medida: ${_selectedIngredient!.unit}\n'
                        'Stock actual: ${_selectedIngredient!.quantity.toStringAsFixed(2)} ${_selectedIngredient!.unit}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(
                        labelText: 'Cantidad comprada',
                        border: OutlineInputBorder(),
                        hintText: 'Ej: 5.0',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa una cantidad.';
                        }
                        final v = double.tryParse(value.trim());
                        if (v == null || v <= 0) {
                          return 'Ingresa una cantidad válida.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _unitPriceController,
                      decoration: const InputDecoration(
                        labelText: 'Precio por unidad',
                        border: OutlineInputBorder(),
                        hintText: 'Ej: 25.00',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa el precio por unidad.';
                        }
                        final v = double.tryParse(value.trim());
                        if (v == null || v <= 0) {
                          return 'Ingresa un precio válido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Fecha de compra: '
                            '${_selectedDate.day.toString().padLeft(2, '0')}/'
                            '${_selectedDate.month.toString().padLeft(2, '0')}/'
                            '${_selectedDate.year}',
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Cambiar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: const Icon(Icons.check),
                        label: Text(
                          _saving ? 'Guardando...' : 'Guardar compra',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
