const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const { verificarToken, soloAdmin } = require('../middleware/auth');
const bcrypt = require('bcryptjs');

// Listar usuarios por rol (cliente o vendedor)
router.get('/', verificarToken, soloAdmin, async (req, res) => {
  try {
    const { rol } = req.query; // 'cliente' o 'vendedor'

    let query = `
      SELECT u.id, u.nombre, u.apellido, u.email, u.telefono, u.estado, u.created_at,
             r.nombre as rol
      FROM usuarios u
      JOIN roles r ON r.id = u.rol_id
      WHERE r.nombre != 'administrador'
    `;
    const params = [];

    if (rol && ['cliente', 'vendedor'].includes(rol)) {
      params.push(rol);
      query += ` AND r.nombre = $${params.length}`;
    }

    query += ' ORDER BY u.created_at DESC';

    const result = await pool.query(query, params);
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al obtener usuarios', error: error.message });
  }
});

// Actualizar propio perfil de usuario
router.put('/perfil', verificarToken, async (req, res) => {
  try {
    const { nombre, apellido, email, telefono, password } = req.body;

    if (!nombre || nombre.trim() === '') {
      return res.status(400).json({ mensaje: 'El nombre no puede estar vacío' });
    }

    if (email) {
      const emailCheck = await pool.query('SELECT id FROM usuarios WHERE email = $1 AND id != $2', [email, req.usuario.id]);
      if (emailCheck.rows.length > 0) {
        return res.status(400).json({ mensaje: 'El correo ya está registrado por otro usuario' });
      }
    }

    let query = `
      UPDATE usuarios
      SET nombre = $1, apellido = $2, email = COALESCE($3, email), telefono = $4, updated_at = NOW()
    `;
    const params = [nombre, apellido || null, email || null, telefono || null];

    if (password && password.trim().length >= 6) {
      const passwordHash = await bcrypt.hash(password, 10);
      params.push(passwordHash);
      query += `, password_hash = $${params.length}`;
    }

    params.push(req.usuario.id);
    query += ` WHERE id = $${params.length}
               RETURNING id, nombre, apellido, email, telefono, estado`;

    const result = await pool.query(query, params);
    if (result.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Usuario no encontrado' });
    }

    const usuarioActualizado = { ...result.rows[0], rol: req.usuario.rol };
    res.json({ mensaje: 'Perfil actualizado correctamente', usuario: usuarioActualizado });
  } catch (error) {
    console.error(error);
    res.status(500).json({ mensaje: 'Error al actualizar perfil', error: error.message });
  }
});

// Cambiar estado (activo / inactivo)
router.put('/:id/estado', verificarToken, soloAdmin, async (req, res) => {
  try {
    const { estado } = req.body;

    if (!['activo', 'inactivo'].includes(estado)) {
      return res.status(400).json({ mensaje: 'Estado inválido' });
    }

    // No permitir modificar administradores
    const check = await pool.query(
      `SELECT r.nombre as rol FROM usuarios u
       JOIN roles r ON r.id = u.rol_id WHERE u.id = $1`,
      [req.params.id]
    );

    if (check.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Usuario no encontrado' });
    }
    if (check.rows[0].rol === 'administrador') {
      return res.status(403).json({ mensaje: 'No se puede modificar un administrador' });
    }

    const result = await pool.query(
      `UPDATE usuarios SET estado = $1, updated_at = NOW()
       WHERE id = $2
       RETURNING id, nombre, email, estado`,
      [estado, req.params.id]
    );

    res.json({ mensaje: 'Estado actualizado', usuario: result.rows[0] });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al cambiar estado', error: error.message });
  }
});

// Eliminar usuario
router.delete('/:id', verificarToken, soloAdmin, async (req, res) => {
  try {
    const check = await pool.query(
      `SELECT r.nombre as rol FROM usuarios u
       JOIN roles r ON r.id = u.rol_id WHERE u.id = $1`,
      [req.params.id]
    );

    if (check.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Usuario no encontrado' });
    }
    if (check.rows[0].rol === 'administrador') {
      return res.status(403).json({ mensaje: 'No se puede eliminar un administrador' });
    }

    await pool.query('DELETE FROM usuarios WHERE id = $1', [req.params.id]);
    res.json({ mensaje: 'Usuario eliminado' });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al eliminar usuario', error: error.message });
  }
});

// Crear usuario (solo administrador)
router.post('/', verificarToken, soloAdmin, async (req, res) => {
  try {
    const { nombre, apellido, email, telefono, password, rol } = req.body;

    if (!nombre || !email || !password || !rol) {
      return res.status(400).json({ mensaje: 'Nombre, email, contraseña y rol son obligatorios' });
    }

    if (!['cliente', 'vendedor'].includes(rol)) {
      return res.status(400).json({ mensaje: 'El rol debe ser cliente o vendedor' });
    }

    if (password.length < 6) {
      return res.status(400).json({ mensaje: 'La contraseña debe tener al menos 6 caracteres' });
    }

    // Verificar email único
    const existe = await pool.query('SELECT id FROM usuarios WHERE email = $1', [email]);
    if (existe.rows.length > 0) {
      return res.status(400).json({ mensaje: 'El correo ya está registrado' });
    }

    // Obtener id del rol
    const rolResult = await pool.query('SELECT id FROM roles WHERE nombre = $1', [rol]);
    if (rolResult.rows.length === 0) {
      return res.status(400).json({ mensaje: 'Rol no encontrado' });
    }

    const passwordHash = await bcrypt.hash(password, 10);

    const result = await pool.query(
      `INSERT INTO usuarios (rol_id, nombre, apellido, email, telefono, password_hash, estado)
       VALUES ($1, $2, $3, $4, $5, $6, 'activo')
       RETURNING id, nombre, apellido, email, telefono, estado`,
      [
        rolResult.rows[0].id,
        nombre,
        apellido || null,
        email,
        telefono || null,
        passwordHash,
      ]
    );

    res.status(201).json({
      mensaje: 'Usuario creado correctamente',
      usuario: { ...result.rows[0], rol },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ mensaje: 'Error al crear usuario', error: error.message });
  }
});

module.exports = router;

