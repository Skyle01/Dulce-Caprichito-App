import 'dart:convert';
import '../models/finance_summary.dart';
import '../models/monthly_finance_point.dart';
import '../services/http_helper.dart';

class FinanceDatabase {
  FinanceDatabase._privateConstructor();
  static final FinanceDatabase instance = FinanceDatabase._privateConstructor();

  Future<FinanceSummary> getSummary() async {
    final resp = await HttpHelper.get('/finances/summary');

    if (resp.statusCode != 200) {
      throw Exception(
        'Error al obtener resumen financiero (${resp.statusCode}): ${resp.body}',
      );
    }

    final Map<String, dynamic> data =
        json.decode(resp.body) as Map<String, dynamic>;
    return FinanceSummary.fromJson(data);
  }

  Future<List<MonthlyFinancePoint>> getMonthlyStats({int? year}) async {
    final endpoint = year != null
        ? '/finances/monthly?year=$year'
        : '/finances/monthly';
    final resp = await HttpHelper.get(endpoint);

    if (resp.statusCode != 200) {
      throw Exception(
        'Error al obtener datos mensuales (${resp.statusCode}): ${resp.body}',
      );
    }

    final List<dynamic> data = json.decode(resp.body) as List<dynamic>;
    return data
        .map((e) => MonthlyFinancePoint.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
