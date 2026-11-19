const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
//const { verificarToken, soloVendedorOAdmin } = require('../middleware/auth');
const { verificarToken, soloVendedorOAdmin, soloAdmin } = require('../middleware/auth');

// ========== CONFIGURACIÓN DE MULTER ==========
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const dir = path.join(__dirname, '../../uploads/productos');
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
    cb(null, dir);
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1e9);
    const ext = path.extname(file.originalname);
    cb(null, `producto-${uniqueSuffix}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // máximo 5 MB
  fileFilter: (req, file, cb) => {
    //const allowed = /jpeg|jpg|png|webp/;
    const allowedMimes = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];
    const allowedExts = ['.jpg', '.jpeg', '.png', '.webp'];
    const ext = file.originalname.toLowerCase().slice(file.originalname.lastIndexOf('.'));
    const isMimeOk = allowedMimes.includes(file.mimetype);
    const isExtOk = allowedExts.includes(ext);
    //const ext = allowed.test(path.extname(file.originalname).toLowerCase());
    //const mime = allowed.test(file.mimetype);
    if (isMimeOk || isExtOk) {
      cb(null, true);
    } else {
      cb(new Error('Solo se permiten imágenes (jpeg, jpg, png, webp)'));
    }
  },
});

// Productos de todos los vendedores (para el admin)
router.get('/admin/vendedores', verificarToken, soloAdmin, async (req, res) => {
  try {
    const { busqueda } = req.query;
    let query = `
      SELECT p.*, c.nombre as categoria, u.nombre as vendedor_nombre,
             (SELECT url_imagen FROM producto_imagenes pi
              WHERE pi.producto_id = p.id AND pi.es_principal = true LIMIT 1) as imagen_principal
      FROM productos p
      JOIN categorias c ON c.id = p.categoria_id
      JOIN usuarios u ON u.id = p.vendedor_id
      JOIN roles r ON r.id = u.rol_id
      WHERE r.nombre = 'vendedor'
    `;
    const params = [];

    if (busqueda) {
      params.push(`%${busqueda}%`);
      query += ` AND (p.nombre ILIKE $${params.length} OR u.nombre ILIKE $${params.length})`;
    }

    query += ' ORDER BY p.created_at DESC';
    const result = await pool.query(query, params);
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error', error: error.message });
  }
});

// Obtener todos los productos activos (para el catálogo del cliente)
// OPTIMIZADO: Paginación, selección de campos mínimos, y header de caché
router.get('/', async (req, res) => {
  try {
    const { categoria_id, busqueda, page, limit: limitParam } = req.query;

    // Paginación con valores por defecto seguros
    const pageNum = Math.max(1, parseInt(page) || 1);
    const limitNum = Math.min(50, Math.max(1, parseInt(limitParam) || 20));
    const offset = (pageNum - 1) * limitNum;

    // Selección de campos mínimos necesarios (optimización: no SELECT *)
    let query = `
      SELECT p.id, p.nombre, p.precio, p.stock, p.estado, p.created_at,
             c.nombre as categoria,
             u.nombre as vendedor_nombre,
             (SELECT url_imagen FROM producto_imagenes pi
              WHERE pi.producto_id = p.id AND pi.es_principal = true LIMIT 1) as imagen_principal
      FROM productos p
      JOIN categorias c ON c.id = p.categoria_id
      JOIN usuarios u ON u.id = p.vendedor_id
      WHERE p.estado = 'activo'
    `;
    let countQuery = `
      SELECT COUNT(*) as total
      FROM productos p
      WHERE p.estado = 'activo'
    `;
    const params = [];
    const countParams = [];

    if (categoria_id) {
      const catId = parseInt(categoria_id);
      if (!isNaN(catId) && catId > 0) {
        params.push(catId);
        countParams.push(catId);
        query += ` AND p.categoria_id = $${params.length}`;
        countQuery += ` AND p.categoria_id = $${countParams.length}`;
      }
    }

    if (busqueda) {
      params.push(`%${busqueda}%`);
      countParams.push(`%${busqueda}%`);
      query += ` AND p.nombre ILIKE $${params.length}`;
      countQuery += ` AND p.nombre ILIKE $${countParams.length}`;
    }

    query += ' ORDER BY p.created_at DESC';
    // Paginación con LIMIT y OFFSET
    params.push(limitNum);
    query += ` LIMIT $${params.length}`;
    params.push(offset);
    query += ` OFFSET $${params.length}`;

    // Ejecutar ambas consultas
    const [result, countResult] = await Promise.all([
      pool.query(query, params),
      pool.query(countQuery, countParams),
    ]);

    const total = parseInt(countResult.rows[0].total);
    const totalPages = Math.ceil(total / limitNum);

    // Header de caché para lecturas públicas (5 segundos)
    res.set('Cache-Control', 'public, max-age=5');

    res.json({
      data: result.rows,
      pagination: {
        page: pageNum,
        limit: limitNum,
        total,
        totalPages,
        hasNext: pageNum < totalPages,
        hasPrev: pageNum > 1,
      },
    });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al obtener productos', error: error.message });
  }
});

// Obtener un producto por ID
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT p.*, c.nombre as categoria, u.nombre as vendedor_nombre, u.id as vendedor_id
       FROM productos p
       JOIN categorias c ON c.id = p.categoria_id
       JOIN usuarios u ON u.id = p.vendedor_id
       WHERE p.id = $1`,
      [req.params.id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Producto no encontrado' });
    }

    // Obtener imágenes
    const imagenes = await pool.query(
      'SELECT * FROM producto_imagenes WHERE producto_id = $1 ORDER BY orden',
      [req.params.id]
    );

    res.json({ ...result.rows[0], imagenes: imagenes.rows });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al obtener producto', error: error.message });
  }
});

/*ANTES
// Crear producto (Vendedor o Admin)
router.post('/', verificarToken, soloVendedorOAdmin, async (req, res) => {
  try {
    const { nombre, descripcion, precio, stock, categoria_id, imagenes } = req.body;

    const result = await pool.query(
      `INSERT INTO productos (categoria_id, vendedor_id, nombre, descripcion, precio, stock)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [categoria_id, req.usuario.id, nombre, descripcion, precio, stock || 0]
    );

    const producto = result.rows[0];

    // Guardar imágenes si vienen
    if (imagenes && Array.isArray(imagenes) && imagenes.length > 0) {
      for (let i = 0; i < imagenes.length; i++) {
        await pool.query(
          `INSERT INTO producto_imagenes (producto_id, url_imagen, es_principal, orden)
           VALUES ($1, $2, $3, $4)`,
          [producto.id, imagenes[i], i === 0, i]
        );
      }
    }

    res.status(201).json({ mensaje: 'Producto creado', producto });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al crear producto', error: error.message });
  }
});
*/

// ========== CREAR PRODUCTO CON IMAGEN ==========
router.post('/', verificarToken, soloVendedorOAdmin, upload.single('imagen'), async (req, res) => {
  try {
    const { nombre, descripcion, precio, stock, categoria_id } = req.body;

    if (!nombre || precio === undefined || precio === null || precio === '' || !categoria_id) {
      return res.status(400).json({ mensaje: 'Faltan campos obligatorios' });
    }

    const precioNum = parseFloat(precio);
    const stockNum = parseInt(stock) || 0;
    const catIdNum = parseInt(categoria_id);

    if (isNaN(precioNum) || precioNum <= 0) {
      return res.status(400).json({ mensaje: 'El precio debe ser un número mayor a cero' });
    }
    if (isNaN(stockNum) || stockNum < 0) {
      return res.status(400).json({ mensaje: 'El stock no puede ser negativo' });
    }
    if (isNaN(catIdNum) || catIdNum <= 0) {
      return res.status(400).json({ mensaje: 'Categoría inválida' });
    }

    const result = await pool.query(
      `INSERT INTO productos (categoria_id, vendedor_id, nombre, descripcion, precio, stock)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [
        catIdNum,
        req.usuario.id,
        nombre.trim(),
        descripcion || null,
        precioNum,
        stockNum,
      ]
    );

    const producto = result.rows[0];

    // Si se subió una imagen, la guardamos
    if (req.file) {
      // URL pública que el frontend podrá usar
      const urlImagen = `/uploads/productos/${req.file.filename}`;

      await pool.query(
        `INSERT INTO producto_imagenes (producto_id, url_imagen, es_principal, orden)
         VALUES ($1, $2, true, 0)`,
        [producto.id, urlImagen]
      );

      producto.imagen_principal = urlImagen;
    }

    res.status(201).json({ mensaje: 'Producto creado', producto });
  } catch (error) {
    console.error(error);
    res.status(500).json({ mensaje: 'Error al crear producto', error: error.message });
  }
});

// Actualizar producto
router.put('/:id', verificarToken, soloVendedorOAdmin, async (req, res) => {
  try {
    const { nombre, descripcion, precio, stock, categoria_id, estado } = req.body;

    // Verificar que el producto pertenece al usuario (o es admin)
    const producto = await pool.query('SELECT * FROM productos WHERE id = $1', [req.params.id]);
    if (producto.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Producto no encontrado' });
    }

    if (req.usuario.rol !== 'administrador' && producto.rows[0].vendedor_id !== req.usuario.id) {
      return res.status(403).json({ mensaje: 'No tienes permiso para editar este producto' });
    }

    const result = await pool.query(
      `UPDATE productos SET
         nombre = COALESCE($1, nombre),
         descripcion = COALESCE($2, descripcion),
         precio = COALESCE($3, precio),
         stock = COALESCE($4, stock),
         categoria_id = COALESCE($5, categoria_id),
         estado = COALESCE($6, estado),
         updated_at = NOW()
       WHERE id = $7
       RETURNING *`,
      [nombre, descripcion, precio, stock, categoria_id, estado, req.params.id]
    );

    res.json({ mensaje: 'Producto actualizado', producto: result.rows[0] });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al actualizar producto', error: error.message });
  }
});

// Eliminar producto
router.delete('/:id', verificarToken, soloVendedorOAdmin, async (req, res) => {
  try {
    const producto = await pool.query('SELECT * FROM productos WHERE id = $1', [req.params.id]);
    if (producto.rows.length === 0) {
      return res.status(404).json({ mensaje: 'Producto no encontrado' });
    }

    if (req.usuario.rol !== 'administrador' && producto.rows[0].vendedor_id !== req.usuario.id) {
      return res.status(403).json({ mensaje: 'No tienes permiso para eliminar este producto' });
    }

    await pool.query('DELETE FROM productos WHERE id = $1', [req.params.id]);
    res.json({ mensaje: 'Producto eliminado' });
  } catch (error) {
    res.status(500).json({ mensaje: 'Error al eliminar producto', error: error.message });
  }
});

// Productos de un vendedor (los míos)
router.get('/mis-productos/lista', verificarToken, soloVendedorOAdmin, async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT p.*, c.nombre as categoria,
              (SELECT url_imagen FROM producto_imagenes pi
               WHERE pi.producto_id = p.id AND pi.es_principal = true LIMIT 1) as imagen_principal
       FROM productos p
       JOIN categorias c ON c.id = p.categoria_id
       WHERE p.vendedor_id = $1
       ORDER BY p.created_at DESC`,
      [req.usuario.id]
    );
    res.json(result.rows);
  } catch (error) {
    res.status(500).json({ mensaje: 'Error', error: error.message });
  }
});

module.exports = router;

