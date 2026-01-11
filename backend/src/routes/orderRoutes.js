// src/routes/orderRoutes.js
const express = require('express');
const router = express.Router();
const orderController = require('../controllers/orderController');

// lista actual (solo no archivados)
router.get('/', orderController.getAllOrders);

// historial (solo archivados)
router.get('/history', orderController.getHistoricalOrders);

// obtener uno
router.get('/:id', orderController.getOrderById);

// crear / actualizar / borrar
router.post('/', orderController.createOrder);
router.put('/:id', orderController.updateOrder);
router.delete('/:id', orderController.deleteOrder);

// actualizar estado (desencadena consumo de inventario si pasa a Realizado)
router.patch('/:id/status', orderController.updateOrderStatus);

// archivar pedido (ocultar de lista principal)
router.patch('/:id/archive', orderController.archiveOrder);

router.delete('/:id', orderController.deleteOrder); // 👈 NUEVO


module.exports = router;
