const express = require('express');
const router = express.Router();
const pool = require('../config/db');

// Obtener todas las categorías
router.get('/', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM categorias WHERE activa = true ORDER BY nombre'
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al obtener categorías', error: error.message });
  }
});

module.exports = router;

