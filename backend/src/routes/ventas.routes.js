const express = require('express');
const router = express.Router();
const pool = require('../config/db');
//const { verificarToken } = require('../middleware/auth');
const { verificarToken, soloAdmin } = require('../middleware/auth');

// Crear una venta (compra del cliente)
router.post('/', verificarToken, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const { items, ultimos_4_digitos } = req.body;
    // items = [{ producto_id, cantidad }]

    if (!items || items.length === 0) {
      return res.status(400).json({ mensaje: 'No hay productos en la compra' });
    }

    let subtotal = 0;
    const detalleItems = [];

    for (const item of items) {
      if (!item.cantidad || !Number.isInteger(Number(item.cantidad)) || Number(item.cantidad) <= 0) {
        throw new Error(`Cantidad inválida para el producto ${item.producto_id || ''}. Debe ser mayor a 0`);
      }
      const cantidad = parseInt(item.cantidad);

      const prod = await client.query(
        'SELECT * FROM productos WHERE id = $1 AND estado = $2 FOR UPDATE',
        [item.producto_id, 'activo']
      );

      if (prod.rows.length === 0) {
        throw new Error(`Producto ${item.producto_id} no disponible`);
      }

      const producto = prod.rows[0];

      if (producto.stock < cantidad) {
        throw new Error(`Stock insuficiente para ${producto.nombre}`);
      }

      const itemSubtotal = producto.precio * cantidad;
      subtotal += itemSubtotal;

      detalleItems.push({
        producto_id: producto.id,
        nombre_producto: producto.nombre,
        precio_unitario: producto.precio,
        cantidad: cantidad,
        subtotal: itemSubtotal,
        vendedor_id: producto.vendedor_id
      });

      // Descontar stock
      await client.query(
        'UPDATE productos SET stock = stock - $1 WHERE id = $2',
        [cantidad, producto.id]
      );
    }

    // Crear la venta
    const ventaResult = await client.query(
      `INSERT INTO ventas (comprador_id, subtotal, total, ultimos_4_digitos)
       VALUES ($1, $2, $3, $4)
       RETURNING *`,
      [req.usuario.id, subtotal, subtotal, ultimos_4_digitos || null]
    );

    const venta = ventaResult.rows[0];

    // Insertar detalle
    for (const d of detalleItems) {
      await client.query(
        `INSERT INTO venta_detalle
         (venta_id, producto_id, nombre_producto, precio_unitario, cantidad, subtotal, vendedor_id)
         VALUES ($1, $2, $3, $4, $5, $6, $7)`,
        [venta.id, d.producto_id, d.nombre_producto, d.precio_unitario, d.cantidad, d.subtotal, d.vendedor_id]
      );
    }

    await client.query('COMMIT');

    res.status(201).json({
      mensaje: 'Compra realizada exitosamente (simulación de pago)',
      venta
    });
  } catch (error) {
    await client.query('ROLLBACK');
    res.status(400).json({ mensaje: error.message });
  } finally {
    client.release();
  }
});

// Historial de compras del cliente
router.get('/mis-compras', verificarToken, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT v.*,
              json_agg(json_build_object(
                'nombre_producto', vd.nombre_producto,
                'cantidad', vd.cantidad,
                'precio_unitario', vd.precio_unitario,
                'subtotal', vd.subtotal,
                'imagen_principal', (SELECT url_imagen FROM producto_imagenes pi WHERE pi.producto_id = vd.producto_id AND pi.es_principal = true LIMIT 1)
              )) as items
       FROM ventas v
       JOIN venta_detalle vd ON vd.venta_id = v.id
       WHERE v.comprador_id = $1
       GROUP BY v.id
       ORDER BY v.fecha_venta DESC`,
      [req.usuario.id]
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error', error: error.message });
  }
});

// Historial de ventas del vendedor
router.get('/mis-ventas', verificarToken, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT vd.*, v.fecha_venta, v.total as total_venta,
              u.nombre as cliente_nombre, u.email as cliente_email,
              (SELECT url_imagen FROM producto_imagenes pi WHERE pi.producto_id = vd.producto_id AND pi.es_principal = true LIMIT 1) as imagen_principal
       FROM venta_detalle vd
       JOIN ventas v ON v.id = vd.venta_id
       JOIN usuarios u ON u.id = v.comprador_id
       WHERE vd.vendedor_id = $1
       ORDER BY v.fecha_venta DESC`,
      [req.usuario.id]
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error', error: error.message });
  }
});

// Historial completo para el administrador
router.get('/admin/historial', verificarToken, soloAdmin, async (req, res) => {
  try {
    const { tipo } = req.query; // 'personales' o 'vendedores'

    let query = `
      SELECT vd.*, v.fecha_venta, v.total as total_venta, v.estado as estado_venta,
             u.nombre as cliente_nombre, u.email as cliente_email,
             vend.nombre as vendedor_nombre, r.nombre as tipo_vendedor,
             cat.nombre as categoria,
             (SELECT url_imagen FROM producto_imagenes pi WHERE pi.producto_id = vd.producto_id AND pi.es_principal = true LIMIT 1) as imagen_principal
      FROM venta_detalle vd
      JOIN ventas v ON v.id = vd.venta_id
      JOIN usuarios u ON u.id = v.comprador_id
      JOIN usuarios vend ON vend.id = vd.vendedor_id
      JOIN roles r ON r.id = vend.rol_id
      LEFT JOIN productos p ON p.id = vd.producto_id
      LEFT JOIN categorias cat ON cat.id = p.categoria_id
    `;

    if (tipo === 'personales') {
      query += ` WHERE r.nombre = 'administrador'`;
    } else if (tipo === 'vendedores') {
      query += ` WHERE r.nombre = 'vendedor'`;
    }

    query += ' ORDER BY v.fecha_venta DESC';

    const result = await pool.query(query);
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error', error: error.message });
  }
});

module.exports = router;

