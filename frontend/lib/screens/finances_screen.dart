import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../database/finance_db.dart';
import '../models/finance_summary.dart';
import '../models/monthly_finance_point.dart';

class FinancesScreen extends StatefulWidget {
  const FinancesScreen({super.key});

  @override
  State<FinancesScreen> createState() => _FinancesScreenState();
}

class _FinancesScreenState extends State<FinancesScreen> {
  FinanceSummary? _summary;
  List<MonthlyFinancePoint> _points = [];
  bool _isLoading = false;
  int? _selectedYear; // null = todos los años

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final summaryFuture = FinanceDatabase.instance.getSummary();
      final statsFuture = FinanceDatabase.instance.getMonthlyStats(
        year: _selectedYear,
      );

      final results = await Future.wait([summaryFuture, statsFuture]);
      final summary = results[0] as FinanceSummary;
      final stats = results[1] as List<MonthlyFinancePoint>;

      setState(() {
        _summary = summary;
        _points = stats;
      });
    } catch (e) {
      debugPrint('Error cargando finanzas: $e');
      setState(() {
        _summary = null;
        _points = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatMoney(double value) {
    // L 1,234.56
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Finanzas')),
      body: SafeArea(
        child: _isLoading && _summary == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  children: [
                    if (_summary != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Resumen general',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface.withOpacity(0.9),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _SummaryCard(
                                title: 'Total vendido',
                                value:
                                    'L ${_formatMoney(_summary!.totalRevenue)}',
                                subtitle: 'Pedidos realizados',
                                color: Colors.greenAccent,
                                icon: Icons.payments_rounded,
                              ),
                              _SummaryCard(
                                title: 'En proceso',
                                value:
                                    'L ${_formatMoney(_summary!.totalPending)}',
                                subtitle: 'Pendiente de entrega',
                                color: Colors.orangeAccent,
                                icon: Icons.local_shipping_outlined,
                              ),
                              _SummaryCard(
                                title: 'Valor inventario',
                                value:
                                    'L ${_formatMoney(_summary!.inventoryValue)}',
                                subtitle: 'Ingredientes actuales',
                                color: Colors.lightBlueAccent,
                                icon: Icons.inventory_2_rounded,
                              ),
                              _SummaryCard(
                                title: 'Ganancia total',
                                value:
                                    'L ${_formatMoney(_summary!.totalProfit)}',
                                subtitle: 'Ingresos - costo ingredientes',
                                color: Colors.pinkAccent,
                                icon: Icons.trending_up_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Icon(
                                Icons.query_stats_rounded,
                                size: 20,
                                color: cs.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Evolución mensual',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface.withOpacity(0.9),
                                ),
                              ),
                              const Spacer(),
                              _buildYearChip(context),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    _buildChartCard(context),
                    _buildMonthlySummary(context),
                    const SizedBox(height: 12),
                    if (_summary != null) _buildQuickStats(context, _summary!),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildYearChip(BuildContext context) {
    final theme = Theme.of(context);
    final currentYear = DateTime.now().year;

    return PopupMenuButton<int?>(
      tooltip: 'Seleccionar año',
      onSelected: (value) {
        setState(() {
          _selectedYear = value;
        });
        _loadData();
      },
      itemBuilder: (context) => [
        PopupMenuItem<int?>(
          value: currentYear,
          child: Text('Año $currentYear'),
        ),
        const PopupMenuItem<int?>(value: null, child: Text('Todos los años')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_month,
              size: 16,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              _selectedYear?.toString() ?? 'Todos',
              style: TextStyle(fontSize: 12, color: theme.colorScheme.primary),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_points.isEmpty) {
      return Container(
        height: 180,
        margin: const EdgeInsets.only(top: 4),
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
        child: Center(
          child: Text(
            'Todavía no hay datos suficientes para la gráfica.\n\n'
            'Registra pedidos y márquelos como Realizado para ver la evolución.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurface.withOpacity(0.7),
            ),
          ),
        ),
      );
    }

    // Datos máximos para escalar el eje Y
    final allValues = <double>[
      ..._points.map((p) => p.revenue),
      ..._points.map((p) => p.profit),
    ];
    final maxValue = allValues.fold<double>(0, (prev, v) => math.max(prev, v));
    final yMax = maxValue <= 0 ? 10.0 : maxValue * 1.2;

    double yInterval;
    if (yMax <= 50) {
      yInterval = 10;
    } else if (yMax <= 200) {
      yInterval = 50;
    } else if (yMax <= 1000) {
      yInterval = 200;
    } else {
      yInterval = (yMax / 5).ceilToDouble();
    }

    // Grupos de barras: por cada mes → 2 barras (Ingresos y Ganancia)
    final barGroups = <BarChartGroupData>[];
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];

      barGroups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 4,
          barRods: [
            BarChartRodData(toY: p.revenue, width: 10),
            BarChartRodData(toY: p.profit, width: 10),
          ],
        ),
      );
    }

    return Container(
      height: 260,
      margin: const EdgeInsets.only(top: 4),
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
            'Ingresos vs ganancia mensual',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Basado solo en pedidos Realizados',
            style: TextStyle(
              fontSize: 11,
              color: cs.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: yMax,
                minY: 0,
                barGroups: barGroups,
                gridData: FlGridData(show: true, drawVerticalLine: false),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= _points.length) {
                          return const SizedBox.shrink();
                        }
                        final label = _points[index].month; // "2025-12"
                        final parts = label.split('-');
                        final monthStr = parts.length == 2 ? parts[1] : label;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            monthStr,
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: yInterval,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(
                    color: cs.outline.withOpacity(0.4),
                    width: 0.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: const [
              _LegendDot(label: 'Ingresos'),
              SizedBox(width: 12),
              _LegendDot(label: 'Ganancia'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlySummary(BuildContext context) {
    if (_points.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    String _formatMoney(double v) => v.toStringAsFixed(2);

    String _formatMonth(String ym) {
      // ym viene como "2025-12"
      final parts = ym.split('-');
      if (parts.length != 2) return ym;
      final year = parts[0];
      final month = parts[1];

      const monthNames = {
        '01': 'Ene',
        '02': 'Feb',
        '03': 'Mar',
        '04': 'Abr',
        '05': 'May',
        '06': 'Jun',
        '07': 'Jul',
        '08': 'Ago',
        '09': 'Sep',
        '10': 'Oct',
        '11': 'Nov',
        '12': 'Dic',
      };

      final mName = monthNames[month] ?? month;
      return '$mName $year';
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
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
            'Resumen por mes',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: cs.onSurface.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 6),
          ..._points.map((p) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatMonth(p.month),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ingresos: L ${_formatMoney(p.revenue)}   '
                    'Costo: L ${_formatMoney(p.cost)}   '
                    'Ganancia: L ${_formatMoney(p.profit)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Pedidos realizados: ${p.ordersCount}',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context, FinanceSummary s) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final margin = s.totalRevenue > 0
        ? (s.totalProfit / s.totalRevenue) * 100
        : 0.0;

    return Container(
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
            'Indicadores rápidos',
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
                  'Pedidos realizados:',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
              Text(
                s.totalOrders.toString(),
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Margen promedio (sobre ventas realizadas):',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
              Text(
                '${margin.toStringAsFixed(1)} %',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: (MediaQuery.of(context).size.width - 16 * 2 - 12) / 2,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 18, color: theme.colorScheme.primary),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;

  const _LegendDot({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.colorScheme.primary.withOpacity(0.8),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}
