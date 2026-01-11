import 'package:flutter/material.dart';

import '../database/purchase_db.dart';
import '../database/finance_db.dart';
import '../models/ingredient_purchase.dart';
import '../models/purchase_history_response.dart';
import '../models/finance_summary.dart';
import 'purchase_form_screen.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  List<IngredientPurchase> _purchases = [];
  double _totalSpent = 0.0;
  double _inventoryValue = 0.0;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _formatDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  String _formatMoney(double v) {
    return v.toStringAsFixed(2);
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
      _loadData();
    }
  }

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
      _loadData();
    }
  }

  void _clearFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final purchasesFuture = PurchaseDatabase.instance.getPurchases(
        startDate: _startDate,
        endDate: _endDate,
      );
      final summaryFuture = FinanceDatabase.instance.getSummary();

      final results = await Future.wait([purchasesFuture, summaryFuture]);

      final PurchaseHistoryResponse ph = results[0] as PurchaseHistoryResponse;
      final FinanceSummary fs = results[1] as FinanceSummary;

      setState(() {
        _purchases = ph.purchases;
        _totalSpent = ph.totalSpent;
        _inventoryValue = fs.inventoryValue;
      });
    } catch (e) {
      debugPrint('Error cargando historial de compras: $e');
      setState(() {
        _purchases = [];
        _totalSpent = 0;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar el historial de compras: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openNewPurchase() async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PurchaseFormScreen()));

    if (result == true) {
      // 1) Recargar historial de compras
      await _loadData();

      // 2) Avisar a la pantalla anterior que hubo una compra
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Compras de inventario')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  children: [
                    // Resumen
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resumen de compras',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface.withOpacity(0.9),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Total gastado en el rango:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ),
                              Text(
                                'L ${_formatMoney(_totalSpent)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Valor actual del inventario:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ),
                              Text(
                                'L ${_formatMoney(_inventoryValue)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Filtros
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _pickStart,
                            child: Text(
                              _startDate == null
                                  ? 'Desde'
                                  : 'Desde: ${_formatDate(_startDate!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _pickEnd,
                            child: Text(
                              _endDate == null
                                  ? 'Hasta'
                                  : 'Hasta: ${_formatDate(_endDate!)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Limpiar filtro',
                          onPressed: _startDate == null && _endDate == null
                              ? null
                              : _clearFilter,
                          icon: const Icon(Icons.clear),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_purchases.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          'No hay compras registradas para este rango de fechas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withOpacity(0.7),
                          ),
                        ),
                      )
                    else
                      ..._purchases.map((p) {
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            title: Text(
                              p.ingredientName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cantidad: ${p.quantity.toStringAsFixed(2)} ${p.unit}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  'Precio unidad: L ${_formatMoney(p.unitPrice)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  'Total: L ${_formatMoney(p.totalCost)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  'Fecha: ${_formatDate(p.purchaseDate)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewPurchase,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Nueva compra'),
      ),
    );
  }
}
