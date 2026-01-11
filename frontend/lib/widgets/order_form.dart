import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../database/order_db.dart';
import '../database/product_db.dart';
import '../models/order.dart';
import '../models/product.dart';

class OrderForm extends StatefulWidget {
  final Order? order;

  const OrderForm({super.key, this.order});

  @override
  State<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<OrderForm> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _titleController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _pickupNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _pickupPhoneController = TextEditingController();
  final _deliveryDateController = TextEditingController();
  final _deliveryTimeController = TextEditingController();
  final _priceController = TextEditingController();

  String _selectedSize = 'Mediano';
  String _selectedStatus = 'En proceso';
  String? _imagePath;
  int? _selectedProductId;
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _initFromOrder();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await ProductDatabase.instance.readAll();
      setState(() {
        _products = products;
      });
    } catch (e) {
      debugPrint('Error al cargar productos: $e');
    }
  }

  void _initFromOrder() {
    final order = widget.order;
    if (order == null) return;

    _titleController.text = order.title;
    _customerNameController.text = order.customerName;
    _pickupNameController.text = order.pickupName;
    _customerPhoneController.text = order.customerPhone ?? '';
    _pickupPhoneController.text = order.pickupPhone ?? '';
    _deliveryDateController.text = order.deliveryDate;
    _deliveryTimeController.text = order.deliveryTime;
    _priceController.text = order.price.toStringAsFixed(2);

    _selectedSize = order.size.isNotEmpty ? order.size : 'Mediano';
    _selectedStatus = order.status.isNotEmpty ? order.status : 'En proceso';
    _imagePath = order.imagePath;
    _selectedProductId = order.productId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _customerNameController.dispose();
    _pickupNameController.dispose();
    _customerPhoneController.dispose();
    _pickupPhoneController.dispose();
    _deliveryDateController.dispose();
    _deliveryTimeController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initialDate = _deliveryDateController.text.isNotEmpty
        ? DateTime.tryParse(_deliveryDateController.text) ?? now
        : now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      helpText: 'Selecciona la fecha de entrega',
    );

    if (picked != null) {
      final formatted =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        _deliveryDateController.text = formatted;
      });
    }
  }

  Future<void> _pickTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: now,
      helpText: 'Selecciona la hora de entrega',
    );

    if (picked != null) {
      setState(() {
        _deliveryTimeController.text = picked.format(context);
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

    if (_deliveryDateController.text.isEmpty ||
        _deliveryTimeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona fecha y hora de entrega')),
      );
      return;
    }

    final now = DateTime.now();
    final createdAt =
        widget.order?.createdAt ?? now.toIso8601String(); // conservar si edita

    final priceText = _priceController.text.replaceAll(',', '.');
    final price = double.tryParse(priceText) ?? 0.0;

    final newOrder = Order(
      id: widget.order?.id,
      productId: _selectedProductId,
      title: _titleController.text.trim(),
      customerName: _customerNameController.text.trim(),
      pickupName: _pickupNameController.text.trim(),
      size: _selectedSize,
      customerPhone: _customerPhoneController.text.trim(),
      pickupPhone: _pickupPhoneController.text.trim(),
      deliveryDate: _deliveryDateController.text.trim(),
      deliveryTime: _deliveryTimeController.text.trim(),
      createdAt: createdAt,
      price: price,
      status: _selectedStatus,
      imagePath: _imagePath,
      cost: widget.order?.cost ?? 0.0,
    );

    try {
      if (widget.order == null) {
        await OrderDatabase.instance.create(newOrder);
      } else {
        await OrderDatabase.instance.update(newOrder);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Error al guardar pedido: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al guardar el pedido. Intenta de nuevo.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.order != null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar pedido' : 'Nuevo pedido')),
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
                                Icons.add_a_photo_outlined,
                                color: Colors.pinkAccent,
                              ),
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Agrega una imagen de referencia del pedido (opcional).',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Producto
                if (_products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      'No hay productos en el catálogo.\nConfigúralos en "Catálogo de productos" para calcular inventario y costos.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  )
                else
                  DropdownButtonFormField<int>(
                    value: _selectedProductId,
                    decoration: const InputDecoration(
                      labelText: 'Producto (para receta e inventario)',
                    ),
                    items: _products.map((p) {
                      return DropdownMenuItem<int>(
                        value: p.id,
                        child: Text(p.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedProductId = value;
                      });
                    },
                  ),

                const SizedBox(height: 14),

                // Título
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del pedido',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre del pedido';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Cliente
                TextFormField(
                  controller: _customerNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del cliente',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre del cliente';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // Quien recoge
                TextFormField(
                  controller: _pickupNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de quien recoge',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa quién recogerá el pedido';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Tamaño
                Row(
                  children: [
                    const Text('Tamaño:'),
                    const SizedBox(width: 16),
                    DropdownButton<String>(
                      value: _selectedSize,
                      items: const [
                        DropdownMenuItem(
                          value: 'Pequeño',
                          child: Text('Pequeño'),
                        ),
                        DropdownMenuItem(
                          value: 'Mediano',
                          child: Text('Mediano'),
                        ),
                        DropdownMenuItem(
                          value: 'Grande',
                          child: Text('Grande'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedSize = value;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Teléfonos
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _customerPhoneController,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono cliente',
                          counterText: '',
                        ),
                        maxLength: 8,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return null; // opcional
                          }
                          if (value.length != 8) {
                            return '8 dígitos';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _pickupPhoneController,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono quien recoge',
                          counterText: '',
                        ),
                        maxLength: 8,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return null; // opcional
                          }
                          if (value.length != 8) {
                            return '8 dígitos';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Fecha y hora
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _deliveryDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Fecha de entrega',
                          suffixIcon: Icon(Icons.date_range),
                        ),
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _deliveryTimeController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Hora de entrega',
                          suffixIcon: Icon(Icons.access_time),
                        ),
                        onTap: _pickTime,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Precio
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Precio de venta',
                    prefixText: 'L ',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el precio';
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

                const SizedBox(height: 16),

                // Estado
                Row(
                  children: [
                    const Text('Estado:'),
                    const SizedBox(width: 16),
                    DropdownButton<String>(
                      value: _selectedStatus,
                      items: const [
                        DropdownMenuItem(
                          value: 'En proceso',
                          child: Text('En proceso'),
                        ),
                        DropdownMenuItem(
                          value: 'Realizado',
                          child: Text('Realizado'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedStatus = value;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Botón guardar
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: Text(
                      isEditing ? 'Guardar cambios' : 'Guardar pedido',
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
