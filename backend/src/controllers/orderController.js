// src/controllers/orderController.js
const db = require('../db');

// GET /api/orders - solo pedidos activos (no archivados)
async function getAllOrders(req, res) {
  try {
    const [rows] = await db.query(
      `SELECT 
         id,
         title,
         customerName,
         pickupName,
         size,
         customerPhone,
         pickupPhone,
         deliveryDate,
         deliveryTime,
         createdAt,
         price,
         status,
         imagePath,
         product_id AS productId,
         cost,
         archived
       FROM orders
       WHERE archived = 0
       ORDER BY createdAt DESC`
    );
    res.json(rows);
  } catch (error) {
    console.error('Error getAllOrders:', error);
    res.status(500).json({ message: 'Error al obtener pedidos' });
  }
}

// GET /api/orders/:id
async function getOrderById(req, res) {
  const { id } = req.params;
  try {
    const [rows] = await db.query(
      `SELECT 
         id,
         title,
         customerName,
         pickupName,
         size,
         customerPhone,
         pickupPhone,
         deliveryDate,
         deliveryTime,
         createdAt,
         price,
         status,
         imagePath,
         product_id AS productId,
         cost
       FROM orders
       WHERE id = ?`,
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }
    res.json(rows[0]);
  } catch (error) {
    console.error('Error getOrderById:', error);
    res.status(500).json({ message: 'Error al obtener pedido' });
  }
}

// POST /api/orders
async function createOrder(req, res) {
  try {
    const {
      title,
      customerName,
      pickupName,
      size,
      customerPhone,
      pickupPhone,
      deliveryDate,
      deliveryTime,
      createdAt,
      price,
      status,
      imagePath,
      productId
    } = req.body;

    const [result] = await db.query(
      `INSERT INTO orders
       (title, customerName, pickupName, size,
        customerPhone, pickupPhone, deliveryDate, deliveryTime,
        createdAt, price, status, imagePath, product_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        title,
        customerName,
        pickupName,
        size,
        customerPhone || null,
        pickupPhone || null,
        deliveryDate,
        deliveryTime,
        createdAt,
        price,
        status || 'En proceso',
        imagePath || null,
        productId || null
      ]
    );

    const [rows] = await db.query(
      `SELECT 
         id,
         title,
         customerName,
         pickupName,
         size,
         customerPhone,
         pickupPhone,
         deliveryDate,
         deliveryTime,
         createdAt,
         price,
         status,
         imagePath,
         product_id AS productId,
         cost
       FROM orders
       WHERE id = ?`,
      [result.insertId]
    );

    res.status(201).json(rows[0]);
  } catch (error) {
    console.error('Error createOrder:', error);
    res.status(500).json({ message: 'Error al crear pedido' });
  }
}

// PUT /api/orders/:id
async function updateOrder(req, res) {
  const { id } = req.params;
  try {
    const {
      title,
      customerName,
      pickupName,
      size,
      customerPhone,
      pickupPhone,
      deliveryDate,
      deliveryTime,
      createdAt,
      price,
      status,
      imagePath,
      productId
    } = req.body;

    const [result] = await db.query(
      `UPDATE orders
       SET title = ?, customerName = ?, pickupName = ?, size = ?,
           customerPhone = ?, pickupPhone = ?, deliveryDate = ?, deliveryTime = ?,
           createdAt = ?, price = ?, status = ?, imagePath = ?, product_id = ?
       WHERE id = ?`,
      [
        title,
        customerName,
        pickupName,
        size,
        customerPhone || null,
        pickupPhone || null,
        deliveryDate,
        deliveryTime,
        createdAt,
        price,
        status,
        imagePath || null,
        productId || null,
        id
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }

    const [rows] = await db.query(
      `SELECT 
         id,
         title,
         customerName,
         pickupName,
         size,
         customerPhone,
         pickupPhone,
         deliveryDate,
         deliveryTime,
         createdAt,
         price,
         status,
         imagePath,
         product_id AS productId,
         cost
       FROM orders
       WHERE id = ?`,
      [id]
    );

    res.json(rows[0]);
  } catch (error) {
    console.error('Error updateOrder:', error);
    res.status(500).json({ message: 'Error al actualizar pedido' });
  }
}

// DELETE /api/orders/:id?restoreInventory=true|false
async function deleteOrder(req, res) {
  const { id } = req.params;
  const restoreInventory = req.query.restoreInventory === 'true';

  const conn = await db.getConnection();

  try {
    await conn.beginTransaction();

    // 1) Obtener pedido
    const [orders] = await conn.query(
      'SELECT id, status, archived FROM orders WHERE id = ? FOR UPDATE',
      [id]
    );

    if (orders.length === 0) {
      await conn.rollback();
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }

    const order = orders[0];

    // Solo permitir borrar pedidos ya Realizados (entregados).
    if (order.status !== 'Realizado') {
      await conn.rollback();
      return res.status(400).json({
        message:
          'Solo puedes eliminar definitivamente pedidos que ya están marcados como Realizado.',
      });
    }

    // 2) Si hay que devolver inventario, sumar lo usado
    if (restoreInventory) {
      const [usages] = await conn.query(
        `SELECT ingredient_id, SUM(quantity_used) AS totalQty
         FROM order_ingredient_usages
         WHERE order_id = ?
         GROUP BY ingredient_id`,
        [id]
      );

      for (const u of usages) {
        const ingredientId = u.ingredient_id;
        const totalQty = Number(u.totalQty || 0);

        if (totalQty > 0) {
          await conn.query(
            `UPDATE ingredients
             SET quantity = quantity + ?
             WHERE id = ?`,
            [totalQty, ingredientId]
          );
        }
      }
    }

    // 3) Borrar pedido (y cascada borra order_ingredient_usages)
    const [result] = await conn.query(
      'DELETE FROM orders WHERE id = ?',
      [id]
    );

    if (result.affectedRows === 0) {
      await conn.rollback();
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }

    await conn.commit();
    res.json({
      message: restoreInventory
        ? 'Pedido eliminado y productos devueltos al inventario.'
        : 'Pedido eliminado definitivamente.',
    });
  } catch (err) {
    await conn.rollback();
    console.error('Error deleteOrder:', err);
    res
      .status(500)
      .json({ message: 'Error al eliminar definitivamente el pedido' });
  } finally {
    conn.release();
  }
}

// Aplica el consumo de inventario para un pedido al pasar a "Realizado"
async function applyInventoryConsumptionForOrder(orderId) {
  const conn = await db.getConnection();
  console.log('>> applyInventoryConsumptionForOrder() llamado para pedido:', orderId);

  try {
    await conn.beginTransaction();

    // 1) Obtener datos del pedido
    const [orderRows] = await conn.query(
      `SELECT id, status, size, product_id, price
       FROM orders
       WHERE id = ?
       FOR UPDATE`,
      [orderId]
    );

    console.log('>> Pedido en DB:', orderRows[0]);

    if (orderRows.length === 0) {
      throw new Error('Pedido no encontrado');
    }

    const order = orderRows[0];

    if (!order.product_id) {
      console.log('>> Pedido sin product_id, no se aplica consumo.');
      await conn.commit();
      return;
    }

    if (!order.size) {
      console.log('>> Pedido sin size, no se aplica consumo.');
      await conn.commit();
      return;
    }

    // ¿Ya hay consumos registrados?
    const [existingUsages] = await conn.query(
      'SELECT id_usage FROM order_ingredient_usages WHERE order_id = ?',
      [orderId]
    );
    console.log('>> Usos existentes para pedido:', existingUsages.length);

    if (existingUsages.length > 0) {
      console.log('>> Ya había consumos registrados. No se repite.');
      await conn.commit();
      return;
    }

    // 2) Obtener receta para ese producto + tamaño
    const [recipeRows] = await conn.query(
      `SELECT ingredient_id, size, quantity
       FROM product_recipes
       WHERE product_id = ? AND size = ?`,
      [order.product_id, order.size]
    );

    console.log('>> Receta encontrada:', recipeRows);

    if (recipeRows.length === 0) {
      console.log('>> No hay receta para ese producto/tamaño. No se aplica consumo.');
      await conn.commit();
      return;
    }

    let totalCost = 0;

    // 3) Recorrer receta y aplicar consumo
    for (const rec of recipeRows) {
      const ingredientId = rec.ingredient_id;
      const qtyNeeded = Number(rec.quantity);

      const [ingRows] = await conn.query(
        `SELECT id, name, quantity, cost
         FROM ingredients
         WHERE id = ?
         FOR UPDATE`,
        [ingredientId]
      );

      if (ingRows.length === 0) {
        throw new Error('Ingrediente de receta no encontrado (id ' + ingredientId + ')');
      }

      const ing = ingRows[0];
      const currentStock = Number(ing.quantity);
      const unitCost = Number(ing.cost);

      console.log(
        `>> Ingrediente "${ing.name}" stock=${currentStock}, necesario=${qtyNeeded}, costo=${unitCost}`
      );

      if (currentStock < qtyNeeded) {
        throw new Error(
          `Stock insuficiente de "${ing.name}". Necesitas ${qtyNeeded}, hay ${currentStock}.`
        );
      }

      const lineCost = qtyNeeded * unitCost;
      totalCost += lineCost;

      // Registrar uso
      await conn.query(
        `INSERT INTO order_ingredient_usages
           (order_id, ingredient_id, size, quantity_used, unit_cost, total_cost)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [orderId, ingredientId, order.size, qtyNeeded, unitCost, lineCost]
      );

      // Descontar inventario
      const [updateResult] = await conn.query(
        `UPDATE ingredients
         SET quantity = quantity - ?
         WHERE id = ?`,
        [qtyNeeded, ingredientId]
      );

      console.log('>> UPDATE ingredients resultado:', updateResult);
    }

    // 4) Guardar costo total del pedido
    await conn.query(
      `UPDATE orders
       SET cost = ?
       WHERE id = ?`,
      [totalCost, orderId]
    );

    console.log('>> Costo total aplicado al pedido:', totalCost);

    await conn.commit();
  } catch (err) {
    await conn.rollback();
    console.error('Error applyInventoryConsumptionForOrder:', err);
    throw err;
  } finally {
    conn.release();
  }
}

// PATCH /api/orders/:id/status
async function updateOrderStatus(req, res) {
  const { id } = req.params;
  const { status } = req.body;

  if (!status) {
    return res
      .status(400)
      .json({ message: 'Estado requerido para actualizar el pedido' });
  }

  try {
    // 1) Obtener estado actual
    const [rows] = await db.query(
      'SELECT id, status FROM orders WHERE id = ?',
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }

    const current = rows[0].status;
    console.log('>> updateOrderStatus pedido:', id, 'estado actual:', current, 'nuevo:', status);

    // Opcional: no permitir retroceder si ya está Realizado
    if (current === 'Realizado' && status !== 'Realizado') {
      return res.status(400).json({
        message:
          'No se puede cambiar el estado de un pedido ya realizado porque el inventario ya fue descontado.',
      });
    }

    // 2) Actualizar estado
    await db.query('UPDATE orders SET status = ? WHERE id = ?', [status, id]);

    // 3) Si pasa a Realizado → aplicar consumo
    if (status === 'Realizado' && current !== 'Realizado') {
      console.log('>> Pedido pasa a Realizado. Aplicando consumo de inventario...');
      try {
        await applyInventoryConsumptionForOrder(id);
      } catch (err) {
        console.error('>> Error aplicando consumo. Revirtiendo estado...');
        // revertir estado
        await db.query('UPDATE orders SET status = ? WHERE id = ?', [current, id]);

        return res.status(400).json({
          message:
            err.message ||
            'Error al aplicar el consumo de inventario para este pedido.',
        });
      }
    }

    res.json({ message: 'Estado actualizado correctamente' });
  } catch (err) {
    console.error('Error updateOrderStatus:', err);
    res
      .status(500)
      .json({ message: 'Error al actualizar el estado del pedido' });
  }
}

// GET /api/orders/history - pedidos archivados (histórico)
async function getHistoricalOrders(req, res) {
  try {
    const [rows] = await db.query(
      `SELECT \n         id,
         title,
         customerName,
         pickupName,
         size,
         customerPhone,
         pickupPhone,
         deliveryDate,
         deliveryTime,
         createdAt,
         price,
         status,
         imagePath,
         product_id AS productId,
         cost,
         archived
       FROM orders
       WHERE archived = 1
       ORDER BY createdAt DESC`
    );

    res.json(rows);
  } catch (err) {
    console.error('Error getHistoricalOrders:', err);
    res.status(500).json({ message: 'Error al obtener historial de pedidos' });
  }
}

// PATCH /api/orders/:id/archive - archivar pedido (ocultar de la lista principal)
async function archiveOrder(req, res) {
  const { id } = req.params;

  try {
    const [rows] = await db.query(
      'SELECT id, status, archived FROM orders WHERE id = ?',
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({ message: 'Pedido no encontrado' });
    }

    const order = rows[0];

    if (order.status !== 'Realizado') {
      return res.status(400).json({
        message:
          'Solo puedes ocultar de la lista los pedidos que ya están marcados como Realizado.',
      });
    }

    if (order.archived === 1) {
      return res.status(400).json({
        message: 'Este pedido ya está oculto de la lista principal.',
      });
    }

    await db.query(
      'UPDATE orders SET archived = 1 WHERE id = ?',
      [id]
    );

    res.json({ message: 'Pedido ocultado de la lista principal.' });
  } catch (err) {
    console.error('Error archiveOrder:', err);
    res
      .status(500)
      .json({ message: 'Error al ocultar el pedido de la lista' });
  }
}

module.exports = {
  getAllOrders,
  getOrderById,
  createOrder,
  updateOrder,
  deleteOrder,
  updateOrderStatus,
  getHistoricalOrders,
  archiveOrder
};
