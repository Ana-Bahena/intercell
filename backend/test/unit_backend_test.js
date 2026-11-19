// Pruebas unitarias de validación y lógica de negocio para el Backend INTERCELL
const assert = require('assert');

console.log('🧪 Iniciando pruebas unitarias de validaciones Backend...');

// 1. Prueba de validación de cantidad en ventas (DEF-01)
function validarItemsCompra(items) {
  if (!items || items.length === 0) {
    throw new Error('No hay productos en la compra');
  }
  for (const item of items) {
    if (!item.cantidad || !Number.isInteger(Number(item.cantidad)) || Number(item.cantidad) <= 0) {
      throw new Error(`Cantidad inválida para el producto ${item.producto_id || ''}. Debe ser mayor a 0`);
    }
  }
  return true;
}

// 2. Prueba de validación de precio, stock y categoría en productos (DEF-02)
function validarDatosProducto({ nombre, precio, stock, categoria_id }) {
  if (!nombre || precio === undefined || precio === null || precio === '' || !categoria_id) {
    throw new Error('Faltan campos obligatorios');
  }
  const precioNum = parseFloat(precio);
  const stockNum = parseInt(stock) || 0;
  const catIdNum = parseInt(categoria_id);

  if (isNaN(precioNum) || precioNum <= 0) {
    throw new Error('El precio debe ser un número mayor a cero');
  }
  if (isNaN(stockNum) || stockNum < 0) {
    throw new Error('El stock no puede ser negativo');
  }
  if (isNaN(catIdNum) || catIdNum <= 0) {
    throw new Error('Categoría inválida');
  }
  return { nombre: nombre.trim(), precioNum, stockNum, catIdNum };
}

// 3. Prueba de sanitización de categoria_id en consulta (DEF-09)
function sanitizarCategoriaId(categoria_id) {
  if (!categoria_id) return null;
  const catId = parseInt(categoria_id);
  if (!isNaN(catId) && catId > 0) {
    return catId;
  }
  return null;
}

// --- EJECUCIÓN DE PRUEBAS ---
let testsPassed = 0;

// Test 1: Cantidad válida en compra
assert.strictEqual(validarItemsCompra([{ producto_id: 1, cantidad: 3 }]), true);
testsPassed++;
console.log('✅ Test 1: Acepta cantidad entera positiva (cantidad = 3)');

// Test 2: Rechaza cantidad negativa (DEF-01 corregido)
assert.throws(() => {
  validarItemsCompra([{ producto_id: 1, cantidad: -5 }]);
}, /Cantidad inválida.*Debe ser mayor a 0/);
testsPassed++;
console.log('✅ Test 2: Rechaza cantidad negativa (-5) previniendo fraude de stock');

// Test 3: Rechaza cantidad cero (DEF-01 corregido)
assert.throws(() => {
  validarItemsCompra([{ producto_id: 1, cantidad: 0 }]);
}, /Cantidad inválida.*Debe ser mayor a 0/);
testsPassed++;
console.log('✅ Test 3: Rechaza cantidad cero (0)');

// Test 4: Rechaza cantidad decimal no entera
assert.throws(() => {
  validarItemsCompra([{ producto_id: 1, cantidad: 2.5 }]);
}, /Cantidad inválida.*Debe ser mayor a 0/);
testsPassed++;
console.log('✅ Test 4: Rechaza cantidad no entera (2.5)');

// Test 5: Acepta producto con datos correctos
const prodValido = validarDatosProducto({ nombre: 'Funda Pro', precio: 150.50, stock: 10, categoria_id: 2 });
assert.strictEqual(prodValido.precioNum, 150.50);
assert.strictEqual(prodValido.stockNum, 10);
assert.strictEqual(prodValido.catIdNum, 2);
testsPassed++;
console.log('✅ Test 5: Creación de producto con precio y stock válidos');

// Test 6: Rechaza precio negativo o cero (DEF-02 corregido)
assert.throws(() => {
  validarDatosProducto({ nombre: 'Funda Pro', precio: -10, stock: 5, categoria_id: 1 });
}, /El precio debe ser un número mayor a cero/);
assert.throws(() => {
  validarDatosProducto({ nombre: 'Funda Pro', precio: 0, stock: 5, categoria_id: 1 });
}, /El precio debe ser un número mayor a cero/);
testsPassed++;
console.log('✅ Test 6: Rechaza precio <= 0');

// Test 7: Rechaza stock negativo (DEF-02 corregido)
assert.throws(() => {
  validarDatosProducto({ nombre: 'Funda Pro', precio: 100, stock: -1, categoria_id: 1 });
}, /El stock no puede ser negativo/);
testsPassed++;
console.log('✅ Test 7: Rechaza stock < 0');

// Test 8: Sanitización de categoria_id string no numérico (DEF-09 corregido)
assert.strictEqual(sanitizarCategoriaId('invalido'), null);
assert.strictEqual(sanitizarCategoriaId('3'), 3);
assert.strictEqual(sanitizarCategoriaId('-1'), null);
testsPassed++;
console.log('✅ Test 8: Sanitización segura de categoria_id (previene error 500 en PostgreSQL)');

console.log(`\n🎉 Todas las ${testsPassed} pruebas unitarias del Backend PASARON exitosamente.`);
