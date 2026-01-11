// src/routes/financeRoutes.js
const express = require('express');
const router = express.Router();

const financeController = require('../controllers/financeController');

router.get('/summary', financeController.getSummary);
router.get('/monthly', financeController.getMonthlyStats);

module.exports = router;
