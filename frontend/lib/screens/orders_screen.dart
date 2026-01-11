import 'dart:io';

import 'package:flutter/material.dart';

import '../database/order_db.dart';
import '../models/order.dart';
import '../widgets/order_form.dart';
import 'order_history_screen.dart';

enum OrderFilter { all, inProcess, done, today }

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final List<Order> _allOrders = [];
  List<Order> _visibleOrders = [];
  bool _isLoading = false;
  OrderFilter _selectedFilter = OrderFilter.all;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await OrderDatabase.instance.readAll();
      setState(() {
        _allOrders
          ..clear()
          ..addAll(data);
      });
      _applyFilters();
    } catch (e) {
      // En un proyecto real podríamos mostrar un SnackBar de error
      debugPrint('Error al cargar pedidos: $e');
      setState(() {
        _visibleOrders = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onFilterChanged(OrderFilter filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _applyFilters();
  }

  void _applyFilters() {
    List<Order> filtered = List<Order>.from(_allOrders);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Filtro por estado/fecha
    switch (_selectedFilter) {
      case OrderFilter.inProcess:
        filtered = filtered
            .where((o) => o.status.toLowerCase() == 'en proceso')
            .toList();
        break;
      case OrderFilter.done:
        filtered = filtered
            .where((o) => o.status.toLowerCase() == 'realizado')
            .toList();
        break;
      case OrderFilter.today:
        filtered = filtered.where((o) {
          final d = _parseDate(o.deliveryDate);
          if (d == null) return false;
          final dd = DateTime(d.year, d.month, d.day);
          return dd == today;
        }).toList();
        break;
      case OrderFilter.all:
        // no filtramos
        break;
    }

    // Ordenar por fecha de entrega (más próxima primero)
    filtered.sort((a, b) {
      final da = _parseDate(a.deliveryDate);
      final db = _parseDate(b.deliveryDate);

      if (da != null && db != null) {
        return da.compareTo(db);
      } else if (da != null) {
        return -1; // a primero
      } else if (db != null) {
        return 1; // b primero
      }

      // Si no hay fecha válida, ordenamos por createdAt como respaldo
      final ca = _parseDateTimeFromCreatedAt(a.createdAt);
      final cb = _parseDateTimeFromCreatedAt(b.createdAt);
      if (ca != null && cb != null) {
        return ca.compareTo(cb);
      }
      return 0;
    });

    setState(() {
      _visibleOrders = filtered;
    });
  }

  DateTime? _parseDate(String date) {
    if (date.isEmpty) return null;
    try {
      // esperamos formato "YYYY-MM-DD"
      return DateTime.parse(date);
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseDateTimeFromCreatedAt(String createdAt) {
    if (createdAt.isEmpty) return null;
    try {
      return DateTime.parse(createdAt);
    } catch (_) {
      return null;
    }
  }

  Future<void> _showForm({Order? order}) async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => OrderForm(order: order)));

    // OrderForm hace Navigator.pop(true) cuando se guarda algo
    if (result == true) {
      await _loadOrders();
    }
  }

  Future<void> _deleteOrder(Order order) async {
    if (order.id == null) return;

    // Solo permitir borrar pedidos Realizados
    if (order.status != 'Realizado') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solo puedes eliminar definitivamente pedidos que ya están marcados como Realizado.',
          ),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar pedido definitivamente'),
        content: const Text(
          '¿Seguro que deseas eliminar este pedido? Esta acción no se puede deshacer.',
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

    if (confirm != true) return;

    // Preguntar si desea restaurar el inventario
    final restoreInventory =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('¿Restaurar inventario?'),
            content: const Text(
              'El inventario de ingredientes ya fue descontado cuando se marcó como Realizado.\n\n'
              '¿Deseas devolver los ingredientes al inventario?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No, mantener descuento'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Sí, restaurar'),
              ),
            ],
          ),
        ) ??
        false;

    try {
      await OrderDatabase.instance.delete(
        order.id!,
        restoreInventory: restoreInventory,
      );
      await _loadOrders();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restoreInventory
                  ? 'Pedido eliminado y productos devueltos al inventario.'
                  : 'Pedido eliminado definitivamente.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error al eliminar pedido: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _toggleStatus(Order order) async {
    // Alternamos entre "En proceso" y "Realizado"
    final current = order.status.toLowerCase();
    final newStatus = current == 'realizado' ? 'En proceso' : 'Realizado';

    // Si intenta pasar de Realizado a otro, ni siquiera preguntamos: ya sabemos que el backend lo bloqueará.
    if (order.status == 'Realizado' && newStatus != 'Realizado') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se puede cambiar el estado de un pedido ya realizado para no alterar las estadísticas.',
          ),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cambiar estado'),
        content: Text(
          '¿Quieres cambiar el estado del pedido "${order.title}" '
          'de "${order.status}" a "$newStatus"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sí, cambiar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await OrderDatabase.instance.updateStatus(order.id!, newStatus);
      await _loadOrders();
    } catch (e) {
      debugPrint('Error al cambiar estado: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al cambiar el estado del pedido.')),
      );
    }
  }

  Future<void> _confirmAndArchive(Order order) async {
    if (order.status != 'Realizado') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solo puedes ocultar de la lista los pedidos que ya están Realizados.',
          ),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ocultar pedido'),
        content: Text(
          'Este pedido ya está marcado como Realizado.\n\n'
          '¿Quieres ocultarlo de la lista principal? '
          'Seguirá disponible en el historial de pedidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sí, ocultar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await OrderDatabase.instance.archive(order.id!);
      await _loadOrders();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pedido oculto. Puedes verlo en el historial.'),
        ),
      );
    } catch (e) {
      debugPrint('Error al ocultar pedido: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al ocultar el pedido.')),
      );
    }
  }

  void _goToHistory() {
    // Importar la pantalla de historial
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const OrderHistoryScreen()))
        .then((_) {
          _loadOrders();
        });
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'realizado') {
      return Colors.green.shade400;
    } else if (s == 'en proceso') {
      return Colors.orange.shade400;
    }
    return Colors.grey.shade500;
  }

  String _statusLabel(String status) {
    final s = status.toLowerCase();
    if (s == 'realizado') return 'Realizado';
    if (s == 'en proceso') return 'En proceso';
    return status;
  }

  Widget _buildFilterChip(OrderFilter filter, String label, IconData icon) {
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

  Widget _buildOrderImage(Order order) {
    if (order.imagePath != null && order.imagePath!.isNotEmpty) {
      final file = File(order.imagePath!);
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
      child: const Icon(Icons.cake_outlined, color: Colors.pinkAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: [
          IconButton(
            tooltip: 'Historial de pedidos',
            icon: const Icon(Icons.history),
            onPressed: _goToHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          // Filtros
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildFilterChip(OrderFilter.all, 'Todos', Icons.list_rounded),
                _buildFilterChip(
                  OrderFilter.inProcess,
                  'En proceso',
                  Icons.pending_actions,
                ),
                _buildFilterChip(
                  OrderFilter.done,
                  'Realizados',
                  Icons.check_circle,
                ),
                _buildFilterChip(OrderFilter.today, 'Para hoy', Icons.today),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _visibleOrders.isEmpty
                ? Center(
                    child: Text(
                      'No hay pedidos para mostrar',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _visibleOrders.length,
                    itemBuilder: (context, index) {
                      final order = _visibleOrders[index];

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showForm(order: order),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildOrderImage(order),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              order.title,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _statusColor(
                                                order.status,
                                              ).withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              _statusLabel(order.status),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: _statusColor(
                                                  order.status,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Cliente: ${order.customerName}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.7),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Entrega: ${order.deliveryDate} • ${order.deliveryTime}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.colorScheme.onSurface
                                              .withOpacity(0.6),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'L ${order.price.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          PopupMenuButton<String>(
                                            onSelected: (value) {
                                              switch (value) {
                                                case 'en_proceso':
                                                  _toggleStatus(order);
                                                  break;
                                                case 'realizado':
                                                  _toggleStatus(order);
                                                  break;
                                                case 'editar':
                                                  _showForm(order: order);
                                                  break;
                                                case 'archivar':
                                                  _confirmAndArchive(order);
                                                  break;
                                                case 'eliminar':
                                                  _deleteOrder(order);
                                                  break;
                                              }
                                            },
                                            itemBuilder: (context) {
                                              return <PopupMenuEntry<String>>[
                                                const PopupMenuItem(
                                                  value: 'en_proceso',
                                                  child: Text(
                                                    'Marcar como En proceso',
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'realizado',
                                                  child: Text(
                                                    'Marcar como Realizado',
                                                  ),
                                                ),
                                                const PopupMenuDivider(),
                                                const PopupMenuItem(
                                                  value: 'editar',
                                                  child: Text('Editar'),
                                                ),
                                                PopupMenuItem(
                                                  value: 'archivar',
                                                  enabled:
                                                      order.status ==
                                                      'Realizado',
                                                  child: const Text(
                                                    'Ocultar de lista',
                                                  ),
                                                ),
                                                const PopupMenuDivider(),
                                                const PopupMenuItem(
                                                  value: 'eliminar',
                                                  child: Text('Eliminar'),
                                                ),
                                              ];
                                            },
                                          ),
                                        ],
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
