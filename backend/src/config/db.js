const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  // Optimización: configuración del pool de conexiones
  max: 20,                       // Máximo de conexiones simultáneas
  idleTimeoutMillis: 30000,      // Cerrar conexión idle tras 30s
  connectionTimeoutMillis: 5000, // Timeout al crear conexión
});

pool.on('connect', () => {
  console.log('✅ Conectado a PostgreSQL');
});

// Keep-alive: mantener al menos una conexión caliente
setInterval(() => {
  pool.query('SELECT 1').catch(() => {});
}, 25000);

module.exports = pool;