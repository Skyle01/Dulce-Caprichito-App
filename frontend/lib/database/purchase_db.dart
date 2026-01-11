import 'dart:convert';
import '../models/purchase_history_response.dart';
import '../services/http_helper.dart';

class PurchaseDatabase {
  PurchaseDatabase._privateConstructor();
  static final PurchaseDatabase instance =
      PurchaseDatabase._privateConstructor();

  Future<void> createPurchase({
    required int ingredientId,
    required double quantity,
    required double unitPrice,
    DateTime? purchaseDate,
  }) async {
    final body = <String, dynamic>{
      'ingredientId': ingredientId,
      'quantity': quantity,
      'unitPrice': unitPrice,
    };

    if (purchaseDate != null) {
      body['purchaseDate'] = purchaseDate.toIso8601String().substring(0, 10);
    }

    final response = await HttpHelper.post('/purchases', jsonEncode(body));

    if (response.statusCode != 201) {
      String msg =
          'Error al registrar compra (${response.statusCode}): ${response.body}';
      try {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['message'] is String) {
          msg = data['message'] as String;
        }
      } catch (_) {}
      throw Exception(msg);
    }
  }

  Future<PurchaseHistoryResponse> getPurchases({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final queryParams = <String, String>{};

    if (startDate != null) {
      queryParams['startDate'] = startDate.toIso8601String().substring(0, 10);
    }
    if (endDate != null) {
      queryParams['endDate'] = endDate.toIso8601String().substring(0, 10);
    }

    final endpoint = queryParams.isEmpty
        ? '/purchases'
        : '/purchases?${queryParams.entries.map((e) => '${e.key}=${e.value}').join('&')}';

    final response = await HttpHelper.get(endpoint);

    if (response.statusCode != 200) {
      String msg =
          'Error al obtener historial de compras (${response.statusCode})';
      try {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['message'] is String) {
          msg = data['message'] as String;
        }
      } catch (_) {}
      throw Exception(msg);
    }

    final Map<String, dynamic> data =
        json.decode(response.body) as Map<String, dynamic>;
    return PurchaseHistoryResponse.fromJson(data);
  }
}
