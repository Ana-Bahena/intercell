const jwt = require('jsonwebtoken');

const verificarToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1]; // Bearer TOKEN

  if (!token) {
    return res.status(401).json({ mensaje: 'Token no proporcionado' });
  }

  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    req.usuario = decoded; // { id, rol, email }
    next();
  } catch (error) {
    return res.status(403).json({ mensaje: 'Token inválido o expirado' });
  }
};

// Middleware para verificar roles
const soloAdmin = (req, res, next) => {
  if (req.usuario.rol !== 'administrador') {
    return res.status(403).json({ mensaje: 'Acceso solo para administradores' });
  }
  next();
};

const soloVendedorOAdmin = (req, res, next) => {
  if (!['vendedor', 'administrador'].includes(req.usuario.rol)) {
    return res.status(403).json({ mensaje: 'Acceso denegado' });
  }
  next();
};

module.exports = { verificarToken, soloAdmin, soloVendedorOAdmin };
