// src/server.js
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/authRoutes');
const ingredientRoutes = require('./routes/ingredientRoutes');
const orderRoutes = require('./routes/orderRoutes');
const productRoutes = require('./routes/productRoutes');
const financeRoutes = require('./routes/financeRoutes');
const purchaseRoutes = require('./routes/purchaseRoutes');
const { verifyToken } = require('./controllers/authController');

const app = express();
const PORT = 3001;

app.use(cors());
app.use(express.json());

// Rutas públicas (sin autenticación)
app.use('/api/auth', authRoutes);

// Rutas protegidas (requieren autenticación)
app.use('/api/ingredients', verifyToken, ingredientRoutes);
app.use('/api/orders', verifyToken, orderRoutes);
app.use('/api/products', verifyToken, productRoutes);
app.use('/api/finances', verifyToken, financeRoutes);
app.use('/api/purchases', verifyToken, purchaseRoutes);



app.get('/', (req, res) => {
  res.send('API Dulce Caprichito funcionando');
});

app.listen(PORT, () => {
  console.log(`Servidor backend escuchando en http://localhost:${PORT}`);
});
