const express = require('express');
const cors = require('cors');
const path = require('path');
require('dotenv').config();

const authRoutes = require('./routes/auth.routes');
const categoriasRoutes = require('./routes/categorias.routes');
const productosRoutes = require('./routes/productos.routes');
const ventasRoutes = require('./routes/ventas.routes');
const usuariosRoutes = require('./routes/usuarios.routes');

const app = express();

app.use(cors());
app.use(express.json({ limit: '10mb' })); // para recibir imágenes

// ========== MIDDLEWARE DE LOGGING DE PETICIONES ==========
app.use((req, res, next) => {
  console.log(`📩 [${new Date().toLocaleTimeString()}] ${req.method} ${req.originalUrl}`);
  next();
});

// ========== SERVIR IMÁGENES DE FORMA PÚBLICA ==========
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

// Rutas
app.use('/api/auth', authRoutes);
app.use('/api/categorias', categoriasRoutes);
app.use('/api/productos', productosRoutes);
app.use('/api/ventas', ventasRoutes);
app.use('/api/usuarios', usuariosRoutes);

// Ruta de prueba
app.get('/', (req, res) => {
  res.json({ mensaje: 'API Auto Accesorios funcionando correctamente' });
});

// ========== MANEJADOR DE RUTAS NO ENCONTRADAS (404 EN JSON) ==========
app.use((req, res) => {
  console.warn(`⚠️ Ruta no encontrada: ${req.method} ${req.originalUrl}`);
  res.status(404).json({ mensaje: `Ruta no encontrada: ${req.method} ${req.originalUrl}` });
});

// ========== MANEJADOR GLOBAL DE ERRORES (500 EN JSON) ==========
app.use((err, req, res, next) => {
  console.error('❌ Error interno en el servidor:', err);
  res.status(500).json({ mensaje: 'Error interno en el servidor', error: err.message });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Servidor corriendo en http://0.0.0.0:${PORT} (escuchando en todas las interfaces de red)`);
});

