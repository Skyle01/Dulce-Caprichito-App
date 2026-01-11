// src/controllers/purchaseController.js
const db = require('../db');

// POST /api/purchases
// body: { ingredientId, quantity, unitPrice, purchaseDate }
exports.createPurchase = async (req, res) => {
  const { ingredientId, quantity, unitPrice, purchaseDate } = req.body;

  if (!ingredientId || !quantity || !unitPrice) {
    return res
      .status(400)
      .json({ message: 'Faltan datos: ingrediente, cantidad o precio.' });
  }

  const conn = await db.getConnection();

  try {
    await conn.beginTransaction();

    // 1) Verificar que el ingrediente existe
    const [ingredients] = await conn.query(
      'SELECT id FROM ingredients WHERE id = ? FOR UPDATE',
      [ingredientId]
    );
    if (ingredients.length === 0) {
      await conn.rollback();
      return res.status(404).json({ message: 'Ingrediente no encontrado.' });
    }

    const q = Number(quantity);
    const up = Number(unitPrice);
    const date =
      purchaseDate && purchaseDate.trim() !== ''
        ? purchaseDate
        : new Date().toISOString().slice(0, 10); // YYYY-MM-DD

    // 2) Insertar compra
    await conn.query(
      `INSERT INTO ingredient_purchases
         (ingredient_id, quantity, unit_price, purchase_date)
       VALUES (?, ?, ?, ?)`,
      [ingredientId, q, up, date]
    );

    // 3) Actualizar stock y costo del ingrediente
    await conn.query(
      `UPDATE ingredients
       SET quantity = quantity + ?,
           cost = ?,          -- asumimos precio por unidad actual
           purchaseDate = ?   -- última fecha de compra (nombre real de la columna)
       WHERE id = ?`,
      [q, up, date, ingredientId]
    );

    await conn.commit();
    res.status(201).json({ message: 'Compra registrada y stock actualizado.' });
  } catch (err) {
    await conn.rollback();
    console.error('Error createPurchase:', err);
    res
      .status(500)
      .json({ message: 'Error al registrar la compra de inventario.' });
  } finally {
    conn.release();
  }
};

// GET /api/purchases?startDate=YYYY-MM-DD&endDate=YYYY-MM-DD
exports.getPurchases = async (req, res) => {
  try {
    const { startDate, endDate } = req.query;

    let baseFilter = 'WHERE 1 = 1';
    const params = [];

    if (startDate) {
      baseFilter += ' AND p.purchase_date >= ?';
      params.push(startDate);
    }
    if (endDate) {
      baseFilter += ' AND p.purchase_date <= ?';
      params.push(endDate);
    }

    const sqlList = `
      SELECT
        p.id,
        p.ingredient_id AS ingredientId,
        i.name AS ingredientName,
        i.unit,
        p.quantity,
        p.unit_price AS unitPrice,
        p.total_cost AS totalCost,
        p.purchase_date AS purchaseDate,
        p.created_at AS createdAt
      FROM ingredient_purchases p
      JOIN ingredients i ON i.id = p.ingredient_id
      ${baseFilter}
      ORDER BY p.purchase_date DESC, p.id DESC
    `;

    const [rows] = await db.query(sqlList, params);

    const sqlAgg = `
      SELECT
        SUM(p.total_cost) AS totalSpent
      FROM ingredient_purchases p
      ${baseFilter}
    `;
    const [agg] = await db.query(sqlAgg, params);
    const totalSpent = Number((agg[0] && agg[0].totalSpent) || 0);

    res.json({
      purchases: rows,
      totalSpent,
    });
  } catch (err) {
    console.error('Error getPurchases:', err);
    res
      .status(500)
      .json({ message: 'Error al obtener el historial de compras.' });
  }
};
