// src/routes/productRoutes.js
const express = require('express');
const router = express.Router();
const productController = require('../controllers/productController');

// Productos
router.get('/', productController.getAllProducts);
router.get('/:id', productController.getProductById);
router.post('/', productController.createProduct);
router.put('/:id', productController.updateProduct);
router.delete('/:id', productController.deleteProduct);

// Recetas de producto
router.get('/:id/recipes', productController.getRecipesByProduct);
router.put('/:id/recipes', productController.saveRecipesForProduct);

module.exports = router;
