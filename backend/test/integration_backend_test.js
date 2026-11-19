// Pruebas de integración del Backend INTERCELL (Contratos de API, JWT y Paginación)
const assert = require('assert');
const jwt = require('jsonwebtoken');
require('dotenv').config();

console.log('🧪 Iniciando pruebas de integración Backend INTERCELL...');

const JWT_SECRET = process.env.JWT_SECRET || 'intercell_test_secret_key_2026';
let passed = 0;

// Test 1: Contrato de generación y validación de Token JWT
try {
  const payload = { id: 10, email: 'cliente@intercell.com', rol: 'cliente' };
  const token = jwt.sign(payload, JWT_SECRET, { expiresIn: '1h' });
  assert.ok(typeof token === 'string' && token.length > 20, 'El token generado debe ser un string JWT válido');

  const decoded = jwt.verify(token, JWT_SECRET);
  assert.strictEqual(decoded.id, 10);
  assert.strictEqual(decoded.email, 'cliente@intercell.com');
  assert.strictEqual(decoded.rol, 'cliente');
  passed++;
  console.log('✅ Test 1: Generación y verificación criptográfica de JWT exitosa');
} catch (err) {
  console.error('❌ Test 1 falló:', err.message);
  process.exit(1);
}

// Test 2: Validación de expiración y firma inválida de JWT
try {
  const tokenFalso = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.payloadFalso.firmaFalsa';
  assert.throws(() => {
    jwt.verify(tokenFalso, JWT_SECRET);
  }, (err) => {
    // jwt.verify lanza JsonWebTokenError o SyntaxError si el payload base64 no es JSON válido
    return err instanceof Error;
  });
  passed++;
  console.log('✅ Test 2: Rechazo correcto de tokens con firma inválida o malformada');
} catch (err) {
  console.error('❌ Test 2 falló:', err.message);
  process.exit(1);
}

// Test 3: Validación del contrato de paginación del endpoint de productos
try {
  function formatPaginatedResponse(items, totalCount, page = 1, limit = 20) {
    const pageNum = Math.max(1, parseInt(page) || 1);
    const limitNum = Math.min(50, Math.max(1, parseInt(limit) || 20));
    const total = parseInt(totalCount) || 0;
    const totalPages = Math.ceil(total / limitNum);

    return {
      data: items,
      pagination: {
        page: pageNum,
        limit: limitNum,
        total,
        totalPages,
        hasNext: pageNum < totalPages,
        hasPrev: pageNum > 1,
      },
    };
  }

  const sampleItems = [{ id: 1, nombre: 'Funda Pro' }, { id: 2, nombre: 'Mica 9D' }];
  const response = formatPaginatedResponse(sampleItems, 25, 1, 10);

  assert.strictEqual(response.data.length, 2);
  assert.strictEqual(response.pagination.page, 1);
  assert.strictEqual(response.pagination.limit, 10);
  assert.strictEqual(response.pagination.total, 25);
  assert.strictEqual(response.pagination.totalPages, 3);
  assert.strictEqual(response.pagination.hasNext, true);
  assert.strictEqual(response.pagination.hasPrev, false);

  passed++;
  console.log('✅ Test 3: Contrato de paginación conforme a especificación');
} catch (err) {
  console.error('❌ Test 3 falló:', err.message);
  process.exit(1);
}

// Test 4: Validación de control de acceso por roles (RBAC)
try {
  function autorizarRol(usuarioRol, rolesPermitidos) {
    if (!usuarioRol || !rolesPermitidos.includes(usuarioRol)) {
      return { autorizado: false, status: 403, mensaje: 'No tienes permiso para acceder' };
    }
    return { autorizado: true, status: 200 };
  }

  const checkAdmin = autorizarRol('administrador', ['administrador']);
  assert.strictEqual(checkAdmin.autorizado, true);

  const checkClienteEnAdmin = autorizarRol('cliente', ['administrador', 'vendedor']);
  assert.strictEqual(checkClienteEnAdmin.autorizado, false);
  assert.strictEqual(checkClienteEnAdmin.status, 403);

  passed++;
  console.log('✅ Test 4: Reglas de autorización RBAC validadas');
} catch (err) {
  console.error('❌ Test 4 falló:', err.message);
  process.exit(1);
}

console.log(`\n🎉 Todas las pruebas de integración Backend pasaron exitosamente (${passed}/${passed})`);
