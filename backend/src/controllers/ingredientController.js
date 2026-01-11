// src/controllers/ingredientController.js
const pool = require('../db');

// GET /api/ingredients
async function getAllIngredients(req, res) {
  try {
    const [rows] = await pool.query(
      'SELECT * FROM ingredients ORDER BY name ASC'
    );
    res.json(rows);
  } catch (error) {
    console.error('Error getAllIngredients:', error);
    res.status(500).json({ message: 'Error al obtener ingredientes' });
  }
}

// GET /api/ingredients/:id
async function getIngredientById(req, res) {
  const { id } = req.params;
  try {
    const [rows] = await pool.query(
      'SELECT * FROM ingredients WHERE id = ?',
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Ingrediente no encontrado' });
    }
    res.json(rows[0]);
  } catch (error) {
    console.error('Error getIngredientById:', error);
    res.status(500).json({ message: 'Error al obtener ingrediente' });
  }
}

// POST /api/ingredients
async function createIngredient(req, res) {
  try {
    const {
      name,
      quantity,
      unit,
      purchaseDate,
      expiryDate,
      cost,
      imagePath
    } = req.body;

    const [result] = await pool.query(
      `INSERT INTO ingredients
       (name, quantity, unit, purchaseDate, expiryDate, cost, imagePath)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        name,
        quantity,
        unit,
        purchaseDate || null,
        expiryDate || null,
        cost,
        imagePath || null
      ]
    );

    const [rows] = await pool.query(
      'SELECT * FROM ingredients WHERE id = ?',
      [result.insertId]
    );

    res.status(201).json(rows[0]);
  } catch (error) {
    console.error('Error createIngredient:', error);
    res.status(500).json({ message: 'Error al crear ingrediente' });
  }
}

// PUT /api/ingredients/:id
async function updateIngredient(req, res) {
  const { id } = req.params;
  try {
    const {
      name,
      quantity,
      unit,
      purchaseDate,
      expiryDate,
      cost,
      imagePath
    } = req.body;

    const [result] = await pool.query(
      `UPDATE ingredients
       SET name = ?, quantity = ?, unit = ?, purchaseDate = ?, expiryDate = ?,
           cost = ?, imagePath = ?
       WHERE id = ?`,
      [
        name,
        quantity,
        unit,
        purchaseDate || null,
        expiryDate || null,
        cost,
        imagePath || null,
        id
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Ingrediente no encontrado' });
    }

    const [rows] = await pool.query(
      'SELECT * FROM ingredients WHERE id = ?',
      [id]
    );

    res.json(rows[0]);
  } catch (error) {
    console.error('Error updateIngredient:', error);
    res.status(500).json({ message: 'Error al actualizar ingrediente' });
  }
}

// DELETE /api/ingredients/:id
async function deleteIngredient(req, res) {
  const { id } = req.params;

  try {
    // 1) ¿Está usado en compras?
    const [purchaseRows] = await pool.query(
      'SELECT id_purchase_detail FROM purchase_details WHERE id_ingredient = ? LIMIT 1',
      [id]
    );

    // 2) ¿Está usado en pedidos (order_ingredient_usages)?
    const [usageRows] = await pool.query(
      'SELECT id_usage FROM order_ingredient_usages WHERE ingredient_id = ? LIMIT 1',
      [id]
    );

    if (purchaseRows.length > 0 || usageRows.length > 0) {
      return res.status(400).json({
        message:
          'No se puede eliminar este ingrediente porque ya fue utilizado en compras o en pedidos. ' +
          'Para conservar el historial, solo puedes editarlo, no borrarlo.',
      });
    }

    // 3) Intentar eliminar
    const [result] = await pool.query(
      'DELETE FROM ingredients WHERE id = ?',
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Ingrediente no encontrado' });
    }

    res.json({ message: 'Ingrediente eliminado correctamente' });
  } catch (err) {
    console.error('Error deleteIngredient:', err);
    res
      .status(500)
      .json({ message: 'Error al eliminar ingrediente en el servidor' });
  }
};

module.exports = {
  getAllIngredients,
  getIngredientById,
  createIngredient,
  updateIngredient,
  deleteIngredient
};