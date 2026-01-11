// lib/database/order_db.dart
import 'dart:convert';
import '../models/order.dart';
import '../services/http_helper.dart';

class OrderDatabase {
  OrderDatabase._init();
  static final OrderDatabase instance = OrderDatabase._init();

  Future<List<Order>> readAll() async {
    try {
      final response = await HttpHelper.get('/orders');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;

        return data
            .map((item) => Order.fromMap(item as Map<String, dynamic>))
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error en readAll (orders): $e');
      return [];
    }
  }

  Future<List<Order>> readHistory() async {
    try {
      final response = await HttpHelper.get('/orders/history');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;

        return data
            .map((item) => Order.fromMap(item as Map<String, dynamic>))
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error en readHistory (orders): $e');
      return [];
    }
  }

  Future<Order> create(Order order) async {
    final Map<String, dynamic> payload = order.toMap();
    payload.remove('id');

    final response = await HttpHelper.post('/orders', jsonEncode(payload));

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Error al crear pedido (${response.statusCode})');
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    return Order.fromMap(data);
  }

  Future<int> update(Order order) async {
    if (order.id == null) {
      throw Exception('El pedido no tiene id para actualizar');
    }

    final Map<String, dynamic> payload = order.toMap();
    payload.remove('id');

    final response = await HttpHelper.put(
      '/orders/${order.id}',
      jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('Error al actualizar pedido (${response.statusCode})');
    }

    return 1;
  }

  Future<int> delete(int id, {bool restoreInventory = false}) async {
    final response = await HttpHelper.delete(
      '/orders/$id?restoreInventory=$restoreInventory',
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al eliminar pedido (${response.statusCode}): ${response.body}',
      );
    }

    return 1;
  }

  Future<void> updateOrderStatus(int id, String status) async {
    final response = await HttpHelper.patch(
      '/orders/$id/status',
      jsonEncode({'status': status}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar estado del pedido (${response.statusCode})',
      );
    }
  }

  Future<void> updateStatus(int id, String status) async {
    final response = await HttpHelper.patch(
      '/orders/$id/status',
      jsonEncode({'status': status}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Error al actualizar estado del pedido (${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<void> archive(int id) async {
    final response = await HttpHelper.patch('/orders/$id/archive', '{}');

    if (response.statusCode != 200) {
      throw Exception(
        'Error al ocultar pedido (${response.statusCode}): ${response.body}',
      );
    }
  }
}
