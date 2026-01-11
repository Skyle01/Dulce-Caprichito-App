// src/controllers/productController.js
const db = require('../db');

// Helpers para mapear columnas DB -> JSON
function mapProductRow(row) {
  return {
    id: row.id_product,
    name: row.name,
    description: row.description,
    base_price: Number(row.base_price),
    created_at: row.created_at,
  };
}

function mapRecipeRow(row) {
  return {
    id: row.id_recipe,
    product_id: row.product_id,
    ingredient_id: row.ingredient_id,
    ingredient_name: row.ingredient_name,
    size: row.size,
    quantity: Number(row.quantity),
  };
}

// GET /api/products
exports.getAllProducts = async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT id_product, name, description, base_price, created_at FROM products ORDER BY name ASC'
    );
    const products = rows.map(mapProductRow);
    res.json(products);
  } catch (err) {
    console.error('Error getAllProducts:', err);
    res.status(500).json({ message: 'Error al obtener productos' });
  }
};

// GET /api/products/:id
exports.getProductById = async (req, res) => {
  const { id } = req.params;
  try {
    const [rows] = await db.query(
      'SELECT id_product, name, description, base_price, created_at FROM products WHERE id_product = ?',
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Producto no encontrado' });
    }
    res.json(mapProductRow(rows[0]));
  } catch (err) {
    console.error('Error getProductById:', err);
    res.status(500).json({ message: 'Error al obtener producto' });
  }
};

// POST /api/products
// body: { name, description?, base_price }
exports.createProduct = async (req, res) => {
  const { name, description, base_price } = req.body;

  if (!name || typeof name !== 'string') {
    return res.status(400).json({ message: 'Nombre de producto requerido' });
  }

  const price = Number(base_price) || 0;

  try {
    const [result] = await db.query(
      'INSERT INTO products (name, description, base_price) VALUES (?, ?, ?)',
      [name.trim(), description || null, price]
    );

    const [rows] = await db.query(
      'SELECT id_product, name, description, base_price, created_at FROM products WHERE id_product = ?',
      [result.insertId]
    );

    res.status(201).json(mapProductRow(rows[0]));
  } catch (err) {
    console.error('Error createProduct:', err);
    res.status(500).json({ message: 'Error al crear producto' });
  }
};

// PUT /api/products/:id
// body: { name, description?, base_price }
exports.updateProduct = async (req, res) => {
  const { id } = req.params;
  const { name, description, base_price } = req.body;

  if (!name || typeof name !== 'string') {
    return res.status(400).json({ message: 'Nombre de producto requerido' });
  }

  const price = Number(base_price) || 0;

  try {
    const [result] = await db.query(
      'UPDATE products SET name = ?, description = ?, base_price = ? WHERE id_product = ?',
      [name.trim(), description || null, price, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Producto no encontrado' });
    }

    const [rows] = await db.query(
      'SELECT id_product, name, description, base_price, created_at FROM products WHERE id_product = ?',
      [id]
    );

    res.json(mapProductRow(rows[0]));
  } catch (err) {
    console.error('Error updateProduct:', err);
    res.status(500).json({ message: 'Error al actualizar producto' });
  }
};

// DELETE /api/products/:id
exports.deleteProduct = async (req, res) => {
  const { id } = req.params;
  try {
    const [result] = await db.query(
      'DELETE FROM products WHERE id_product = ?',
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Producto no encontrado' });
    }

    res.json({ message: 'Producto eliminado correctamente' });
  } catch (err) {
    console.error('Error deleteProduct:', err);
    res.status(500).json({ message: 'Error al eliminar producto' });
  }
};

// ========== RECETAS ==========

// GET /api/products/:id/recipes
exports.getRecipesByProduct = async (req, res) => {
  const { id } = req.params;

  try {
    const [rows] = await db.query(
      `SELECT
         pr.id_recipe,
         pr.product_id,
         pr.ingredient_id,
         i.name AS ingredient_name,
         pr.size,
         pr.quantity
       FROM product_recipes pr
       JOIN ingredients i ON i.id = pr.ingredient_id
       WHERE pr.product_id = ?
       ORDER BY pr.size, ingredient_name`,
      [id]
    );

    const recipes = rows.map(mapRecipeRow);
    res.json(recipes);
  } catch (err) {
    console.error('Error getRecipesByProduct:', err);
    res.status(500).json({ message: 'Error al obtener recetas del producto' });
  }
};

// PUT /api/products/:id/recipes
// body: { recipes: [ { ingredient_id, size, quantity } ] }
exports.saveRecipesForProduct = async (req, res) => {
  const { id } = req.params;
  const { recipes } = req.body;

  if (!Array.isArray(recipes)) {
    return res.status(400).json({ message: 'Formato de recetas inválido' });
  }

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Borrar recetas anteriores
    await conn.query(
      'DELETE FROM product_recipes WHERE product_id = ?',
      [id]
    );

    // Insertar nuevas
    for (const r of recipes) {
      const ingredientId = Number(r.ingredient_id);
      const quantity = Number(r.quantity);
      const size = r.size;

      if (!ingredientId || !size || !quantity || quantity <= 0) {
        continue;
      }

      await conn.query(
        `INSERT INTO product_recipes (product_id, ingredient_id, size, quantity)
         VALUES (?, ?, ?, ?)`,
        [id, ingredientId, size, quantity]
      );
    }

    await conn.commit();

    // Devolver recetas actuales
    const [rows] = await db.query(
      `SELECT
         pr.id_recipe,
         pr.product_id,
         pr.ingredient_id,
         i.name AS ingredient_name,
         pr.size,
         pr.quantity
       FROM product_recipes pr
       JOIN ingredients i ON i.id = pr.ingredient_id
       WHERE pr.product_id = ?
       ORDER BY pr.size, ingredient_name`,
      [id]
    );

    res.json(rows.map(mapRecipeRow));
  } catch (err) {
    await conn.rollback();
    console.error('Error saveRecipesForProduct:', err);
    res.status(500).json({ message: 'Error al guardar recetas del producto' });
  } finally {
    conn.release();
  }
};
