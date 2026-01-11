import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../database/ingredient_db.dart';
import '../models/ingredient.dart';

class IngredientForm extends StatefulWidget {
  final Ingredient? ingredient;

  const IngredientForm({super.key, this.ingredient});

  @override
  State<IngredientForm> createState() => _IngredientFormState();
}

class _IngredientFormState extends State<IngredientForm> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _purchaseDateController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _costController = TextEditingController();

  String _selectedUnit = 'g';
  final List<String> _units = ['g', 'kg', 'ml', 'L', 'unidad', 'pieza'];

  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _initFromIngredient();
  }

  void _initFromIngredient() {
    final ingredient = widget.ingredient;
    if (ingredient == null) return;

    _nameController.text = ingredient.name;
    _quantityController.text = ingredient.quantity.toStringAsFixed(2);
    _selectedUnit = ingredient.unit.isNotEmpty ? ingredient.unit : 'g';
    _purchaseDateController.text = ingredient.purchaseDate ?? '';
    _expiryDateController.text = ingredient.expiryDate ?? '';
    _costController.text = ingredient.cost.toStringAsFixed(2);
    _imagePath = ingredient.imagePath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _purchaseDateController.dispose();
    _expiryDateController.dispose();
    _costController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    TextEditingController controller,
    String helpText,
  ) async {
    final now = DateTime.now();
    DateTime initial = now;

    if (controller.text.isNotEmpty) {
      final parsed = DateTime.tryParse(controller.text);
      if (parsed != null) {
        initial = parsed;
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
      helpText: helpText,
    );

    if (picked != null) {
      final formatted =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        controller.text = formatted;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _imagePath = picked.path;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final quantityText = _quantityController.text.replaceAll(',', '.');
    final costText = _costController.text.replaceAll(',', '.');

    final quantity = double.tryParse(quantityText) ?? 0.0;
    final cost = double.tryParse(costText) ?? 0.0;

    final ingredient = Ingredient(
      id: widget.ingredient?.id,
      name: _nameController.text.trim(),
      quantity: quantity,
      unit: _selectedUnit,
      purchaseDate: _purchaseDateController.text.trim().isEmpty
          ? null
          : _purchaseDateController.text.trim(),
      expiryDate: _expiryDateController.text.trim().isEmpty
          ? null
          : _expiryDateController.text.trim(),
      cost: cost,
      imagePath: _imagePath,
    );

    try {
      if (widget.ingredient == null) {
        await IngredientDatabase.instance.create(ingredient);
      } else {
        await IngredientDatabase.instance.update(ingredient);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Error al guardar ingrediente: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al guardar el ingrediente. Intenta de nuevo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.ingredient != null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar ingrediente' : 'Nuevo ingrediente'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Imagen
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: _imagePath != null && _imagePath!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.file(
                                File(_imagePath!),
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                color: Colors.pink.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: theme.colorScheme.primary.withOpacity(
                                    0.3,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: Colors.pinkAccent,
                              ),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Agrega una foto de referencia del ingrediente (opcional).',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Nombre
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del ingrediente',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre del ingrediente';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Cantidad y unidad
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _quantityController,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad',
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa la cantidad';
                          }
                          final parsed = double.tryParse(
                            value.replaceAll(',', '.'),
                          );
                          if (parsed == null) {
                            return 'Número inválido';
                          }
                          if (parsed < 0) {
                            return 'No puede ser negativo';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: DropdownButtonFormField<String>(
                        value: _units.contains(_selectedUnit)
                            ? _selectedUnit
                            : _units.first,
                        decoration: const InputDecoration(labelText: 'Unidad'),
                        items: _units
                            .map(
                              (u) => DropdownMenuItem(value: u, child: Text(u)),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedUnit = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Fechas
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _purchaseDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha de compra',
                          suffixIcon: Icon(Icons.date_range),
                        ),
                        onTap: () => _pickDate(
                          _purchaseDateController,
                          'Selecciona la fecha de compra',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _expiryDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha de caducidad',
                          suffixIcon: Icon(Icons.event_busy),
                        ),
                        onTap: () => _pickDate(
                          _expiryDateController,
                          'Selecciona la fecha de caducidad',
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Costo
                TextFormField(
                  controller: _costController,
                  decoration: const InputDecoration(
                    labelText: 'Costo por unidad',
                    prefixText: 'L ',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el costo';
                    }
                    final parsed = double.tryParse(value.replaceAll(',', '.'));
                    if (parsed == null) {
                      return 'Número inválido';
                    }
                    if (parsed < 0) {
                      return 'No puede ser negativo';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Botón guardar
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: Text(
                      isEditing ? 'Guardar cambios' : 'Guardar ingrediente',
                    ),
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
