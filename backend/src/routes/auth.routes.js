const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

// REGISTRO
router.post('/registro', async (req, res) => {
  try {
    const { nombre, apellido, email, telefono, password, rol } = req.body;

    // Validar rol permitido en registro
    if (!['cliente', 'vendedor'].includes(rol)) {
      return res.status(400).json({ mensaje: 'Rol no válido para registro' });
    }

    // Verificar si el email ya existe
    const existe = await pool.query('SELECT id FROM usuarios WHERE email = $1', [email]);
    if (existe.rows.length > 0) {
      return res.status(400).json({ mensaje: 'El correo ya está registrado' });
    }

    // Obtener id del rol
    const rolResult = await pool.query('SELECT id FROM roles WHERE nombre = $1', [rol]);
    if (rolResult.rows.length === 0) {
      return res.status(400).json({ mensaje: 'Rol no encontrado' });
    }
    const rolId = rolResult.rows[0].id;

    // Hashear contraseña
    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(password, salt);

    // Insertar usuario
    const result = await pool.query(
      `INSERT INTO usuarios (rol_id, nombre, apellido, email, telefono, password_hash)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, nombre, apellido, email, telefono, estado`,
      [rolId, nombre, apellido || null, email, telefono || null, passwordHash]
    );

    const usuario = result.rows[0];

    // Generar token
    const token = jwt.sign(
      { id: usuario.id, email: usuario.email, rol },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.status(201).json({
      mensaje: 'Usuario registrado correctamente',
      token,
      usuario: { ...usuario, rol }
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ mensaje: 'Error en el servidor', error: error.message });
  }
});

// LOGIN
router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    const result = await pool.query(
      `SELECT u.*, r.nombre as rol
       FROM usuarios u
       JOIN roles r ON r.id = u.rol_id
       WHERE u.email = $1`,
      [email]
    );

    if (result.rows.length === 0) {
      return res.status(400).json({ mensaje: 'Correo o contraseña incorrectos' });
    }

    const usuario = result.rows[0];

    if (usuario.estado === 'inactivo') {
      return res.status(403).json({ mensaje: 'Tu cuenta está inactiva. Contacta al administrador.' });
    }

    const passwordValido = await bcrypt.compare(password, usuario.password_hash);
    if (!passwordValido) {
      return res.status(400).json({ mensaje: 'Correo o contraseña incorrectos' });
    }

    // Actualizar last_login
    await pool.query('UPDATE usuarios SET last_login = NOW() WHERE id = $1', [usuario.id]);

    const token = jwt.sign(
      { id: usuario.id, email: usuario.email, rol: usuario.rol },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.json({
      mensaje: 'Login exitoso',
      token,
      usuario: {
        id: usuario.id,
        nombre: usuario.nombre,
        apellido: usuario.apellido,
        email: usuario.email,
        telefono: usuario.telefono,
        rol: usuario.rol,
        estado: usuario.estado,
        foto_perfil_url: usuario.foto_perfil_url
      }
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ mensaje: 'Error en el servidor', error: error.message });
  }
});

module.exports = router;

