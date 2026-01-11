import 'package:flutter/material.dart';

import '../database/order_db.dart';
import '../models/order.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final List<Order> _orders = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await OrderDatabase.instance.readHistory();
      setState(() {
        _orders
          ..clear()
          ..addAll(data);
      });
    } catch (e) {
      debugPrint('Error al cargar historial: $e');
      setState(() {
        _orders.clear();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _confirmAndDelete(
    Order order, {
    required bool restoreInventory,
  }) async {
    final actionText = restoreInventory
        ? 'Eliminar y devolver productos al inventario'
        : 'Eliminar definitivamente (sin devolver productos)';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar pedido'),
        content: Text(
          'Pedido: "${order.title}"\n'
          'Estado: ${order.status}\n\n'
          '$actionText.\n\n'
          'Esta acción quitará el pedido de las estadísticas financieras. '
          '¿Seguro que quieres continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await OrderDatabase.instance.delete(
        order.id!,
        restoreInventory: restoreInventory,
      );
      await _loadHistory();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            restoreInventory
                ? 'Pedido eliminado y productos devueltos al inventario.'
                : 'Pedido eliminado definitivamente.',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Error al eliminar pedido: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al eliminar el pedido: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Historial de pedidos')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
          ? Center(
              child: Text(
                'No hay pedidos en el historial.\n\n'
                'Los pedidos que ocultes de la lista principal aparecerán aquí.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView.builder(
                itemCount: _orders.length,
                itemBuilder: (context, index) {
                  final order = _orders[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      title: Text(
                        order.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${order.customerName} • ${order.pickupName}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Entrega: ${order.deliveryTime} • ${order.size}',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(
                                0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Estado: ${order.status}',
                            style: TextStyle(
                              fontSize: 12,
                              color: order.status == 'Realizado'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Costo ingredientes: L ${order.cost.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          switch (value) {
                            case 'delete_keep':
                              _confirmAndDelete(order, restoreInventory: false);
                              break;
                            case 'delete_restore':
                              _confirmAndDelete(order, restoreInventory: true);
                              break;
                          }
                        },
                        itemBuilder: (context) {
                          return <PopupMenuEntry<String>>[
                            const PopupMenuItem(
                              value: 'delete_keep',
                              child: Text('Eliminar (sin devolver inventario)'),
                            ),
                            const PopupMenuItem(
                              value: 'delete_restore',
                              child: Text('Eliminar y devolver inventario'),
                            ),
                          ];
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
