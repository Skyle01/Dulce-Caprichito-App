// src/controllers/authController.js
const jwt = require('jsonwebtoken');

// Credenciales de acceso (puedes cambiar esto por una tabla de usuarios en el futuro)
const ADMIN_USERNAME = 'admin';
const ADMIN_PASSWORD = 'dulce2024'; // Cambiar en producción
const JWT_SECRET = 'dulce_caprichito_secret_key_2024'; // Cambiar en producción
const JWT_EXPIRE = '7d'; // El token expira en 7 días

// POST /api/auth/login
async function login(req, res) {
  try {
    const { username, password } = req.body;

    // Validar que se enviaron credenciales
    if (!username || !password) {
      return res.status(400).json({ 
        message: 'Usuario y contraseña son requeridos' 
      });
    }

    // Validar credenciales
    if (username !== ADMIN_USERNAME || password !== ADMIN_PASSWORD) {
      return res.status(401).json({ 
        message: 'Usuario o contraseña incorrectos' 
      });
    }

    // Generar JWT
    const token = jwt.sign(
      { 
        username: ADMIN_USERNAME,
        role: 'admin',
        loginTime: new Date().toISOString()
      },
      JWT_SECRET,
      { expiresIn: JWT_EXPIRE }
    );

    res.json({
      success: true,
      message: 'Autenticación exitosa',
      token,
      expiresIn: JWT_EXPIRE
    });
  } catch (error) {
    console.error('Error login:', error);
    res.status(500).json({ message: 'Error al procesar login' });
  }
}

// POST /api/auth/logout
async function logout(req, res) {
  try {
    // En una implementación simple, el logout se maneja en el frontend
    // eliminando el token del storage local
    res.json({
      success: true,
      message: 'Sesión cerrada correctamente'
    });
  } catch (error) {
    console.error('Error logout:', error);
    res.status(500).json({ message: 'Error al procesar logout' });
  }
}

// Middleware para verificar JWT
function verifyToken(req, res, next) {
  try {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1]; // Bearer TOKEN

    if (!token) {
      return res.status(401).json({ 
        message: 'Token no proporcionado' 
      });
    }

    jwt.verify(token, JWT_SECRET, (err, decoded) => {
      if (err) {
        console.error('Token verification error:', err.message);
        return res.status(403).json({ 
          message: 'Token inválido o expirado' 
        });
      }
      req.user = decoded;
      next();
    });
  } catch (error) {
    console.error('Error verifyToken:', error);
    res.status(500).json({ message: 'Error al verificar token' });
  }
}

module.exports = {
  login,
  logout,
  verifyToken
};
