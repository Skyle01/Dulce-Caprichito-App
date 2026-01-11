// src/controllers/financeController.js
const db = require('../db');

// GET /api/finances/summary
exports.getSummary = async (req, res) => {
  try {
    // Totales de pedidos (usando price y cost)
    const [orderAgg] = await db.query(
      `SELECT
         SUM(CASE WHEN status = 'Realizado' THEN price ELSE 0 END) AS totalRevenue,
         SUM(CASE WHEN status <> 'Realizado' AND archived = 0 THEN price ELSE 0 END) AS totalPending,
         SUM(CASE WHEN status = 'Realizado' THEN cost ELSE 0 END) AS totalCost,
         COUNT(*) AS totalOrders,
         SUM(CASE WHEN status = 'Realizado' THEN (price - cost) ELSE 0 END) AS totalProfit
       FROM orders`
    );

    const summary = orderAgg[0] || {
      totalRevenue: 0,
      totalPending: 0,
      totalCost: 0,
      totalOrders: 0,
      totalProfit: 0,
    };

    // Valor del inventario actual
    const [invAgg] = await db.query(
      `SELECT
         SUM(quantity * cost) AS inventoryValue
       FROM ingredients`
    );

    const inventory = invAgg[0] || { inventoryValue: 0 };

    res.json({
      totalRevenue: Number(summary.totalRevenue || 0),
      totalPending: Number(summary.totalPending || 0),
      totalCost: Number(summary.totalCost || 0),
      totalOrders: Number(summary.totalOrders || 0),
      totalProfit: Number(summary.totalProfit || 0),
      inventoryValue: Number(inventory.inventoryValue || 0),
    });
  } catch (err) {
    console.error('Error getSummary:', err);
    res.status(500).json({ message: 'Error al obtener resumen financiero' });
  }
};
// GET /api/finances/monthly
// Opcional: ?year=2025
exports.getMonthlyStats = async (req, res) => {
  try {
    const { year } = req.query;

    let sql = `
      SELECT
        DATE_FORMAT(created_at, '%Y-%m') AS ym,
        SUM(CASE WHEN status = 'Realizado' THEN price ELSE 0 END) AS revenue,
        SUM(CASE WHEN status = 'Realizado' THEN cost ELSE 0 END) AS cost,
        SUM(CASE WHEN status = 'Realizado' THEN (price - cost) ELSE 0 END) AS profit,
        COUNT(*) AS ordersCount
      FROM orders
      WHERE 1 = 1
    `;
    const params = [];

    if (year) {
      sql += ' AND YEAR(created_at) = ?';
      params.push(year);
    }

    sql += ' GROUP BY ym ORDER BY ym';

    const [rows] = await db.query(sql, params);

    const result = rows.map((r) => ({
      month: r.ym, // "2025-12"
      revenue: Number(r.revenue || 0),
      cost: Number(r.cost || 0),
      profit: Number(r.profit || 0),
      ordersCount: Number(r.ordersCount || 0),
    }));

    res.json(result);
  } catch (err) {
    console.error('Error getMonthlyStats:', err);
    res.status(500).json({ message: 'Error al obtener datos mensuales' });
  }
};
