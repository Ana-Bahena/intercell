/**
 * PRÁCTICA 12 — Script de pruebas de estrés, resiliencia y rendimiento
 * Proyecto INTERCELL
 * 
 * Ejecutar: node test/stress_test.js
 */

const http = require('http');
const https = require('https');

const BASE = 'http://localhost:3000';
let TOKEN = null;

// ─── Utilidades ───
function httpRequest(method, path, body, headers = {}) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, BASE);
    const opts = {
      hostname: url.hostname,
      port: url.port,
      path: url.pathname + url.search,
      method,
      headers: { 'Content-Type': 'application/json', ...headers },
    };
    const start = process.hrtime.bigint();
    const req = http.request(opts, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => {
        const elapsed = Number(process.hrtime.bigint() - start) / 1e6; // ms
        resolve({
          status: res.statusCode,
          body: data,
          time: elapsed,
          size: Buffer.byteLength(data),
        });
      });
    });
    req.on('error', (e) => {
      const elapsed = Number(process.hrtime.bigint() - start) / 1e6;
      reject({ error: e.message, time: elapsed });
    });
    req.setTimeout(10000, () => {
      req.destroy(new Error('timeout'));
    });
    if (body) req.write(typeof body === 'string' ? body : JSON.stringify(body));
    req.end();
  });
}

async function login() {
  const r = await httpRequest('POST', '/api/auth/login', {
    email: 'admin@intercell.com',
    password: 'admin123',
  });
  const d = JSON.parse(r.body);
  TOKEN = d.token;
  return TOKEN;
}

function authHeaders() {
  return { Authorization: `Bearer ${TOKEN}` };
}

function stats(times) {
  const sorted = [...times].sort((a, b) => a - b);
  const sum = sorted.reduce((a, b) => a + b, 0);
  const avg = sum / sorted.length;
  const min = sorted[0];
  const max = sorted[sorted.length - 1];
  const p90 = sorted[Math.ceil(sorted.length * 0.9) - 1];
  const p95 = sorted[Math.ceil(sorted.length * 0.95) - 1];
  const stddev = Math.sqrt(
    sorted.reduce((s, t) => s + (t - avg) ** 2, 0) / sorted.length
  );
  return { count: sorted.length, avg, min, max, p90, p95, stddev };
}

// ─── Fase 3: Pruebas de estrés API ───
async function stressTestRead(concurrency, total) {
  console.log(`\n--- Estrés LECTURA: ${concurrency} concurrentes, ${total} solicitudes ---`);
  const times = [];
  const errors = [];
  const codes = {};
  let completed = 0;

  const worker = async () => {
    while (completed < total) {
      completed++;
      try {
        const r = await httpRequest('GET', '/api/productos');
        times.push(r.time);
        codes[r.status] = (codes[r.status] || 0) + 1;
      } catch (e) {
        errors.push(e);
      }
    }
  };

  const start = Date.now();
  const workers = Array.from({ length: concurrency }, () => worker());
  await Promise.all(workers);
  const totalTime = (Date.now() - start) / 1000;

  const s = stats(times);
  const rps = times.length / totalTime;
  const errPct = (errors.length / total) * 100;

  console.log(`  Completadas: ${times.length}/${total}`);
  console.log(`  RPS: ${rps.toFixed(1)}`);
  console.log(`  Avg: ${s.avg.toFixed(1)} ms | Min: ${s.min.toFixed(1)} ms | Max: ${s.max.toFixed(1)} ms`);
  console.log(`  P90: ${s.p90.toFixed(1)} ms | P95: ${s.p95.toFixed(1)} ms`);
  console.log(`  StdDev: ${s.stddev.toFixed(1)} ms`);
  console.log(`  Errores: ${errors.length} (${errPct.toFixed(1)}%)`);
  console.log(`  Códigos HTTP:`, codes);
  console.log(`  Tiempo total: ${totalTime.toFixed(2)} s`);
  return { rps, ...s, errPct, codes, totalTime };
}

async function stressTestWrite(concurrency, total) {
  console.log(`\n--- Estrés ESCRITURA: ${concurrency} concurrentes, ${total} solicitudes ---`);
  const times = [];
  const errors = [];
  const codes = {};
  let completed = 0;
  let seq = 0;

  const worker = async () => {
    while (completed < total) {
      completed++;
      const n = ++seq;
      try {
        const body = {
          email: 'admin@intercell.com',
          password: 'admin123',
        };
        const r = await httpRequest('POST', '/api/auth/login', body);
        times.push(r.time);
        codes[r.status] = (codes[r.status] || 0) + 1;
      } catch (e) {
        errors.push(e);
      }
    }
  };

  const start = Date.now();
  const workers = Array.from({ length: concurrency }, () => worker());
  await Promise.all(workers);
  const totalTime = (Date.now() - start) / 1000;

  const s = stats(times);
  const rps = times.length / totalTime;
  const errPct = (errors.length / total) * 100;

  console.log(`  Completadas: ${times.length}/${total}`);
  console.log(`  RPS: ${rps.toFixed(1)}`);
  console.log(`  Avg: ${s.avg.toFixed(1)} ms | Min: ${s.min.toFixed(1)} ms | Max: ${s.max.toFixed(1)} ms`);
  console.log(`  P90: ${s.p90.toFixed(1)} ms | P95: ${s.p95.toFixed(1)} ms`);
  console.log(`  StdDev: ${s.stddev.toFixed(1)} ms`);
  console.log(`  Errores: ${errors.length} (${errPct.toFixed(1)}%)`);
  console.log(`  Códigos HTTP:`, codes);
  console.log(`  Tiempo total: ${totalTime.toFixed(2)} s`);
  return { rps, ...s, errPct, codes, totalTime };
}

// ─── Fase 4: Pruebas avanzadas de BD ───
async function dbTests() {
  console.log('\n=== FASE 4: PRUEBAS AVANZADAS DE BD ===');

  // 1. Consulta individual por ID
  console.log('\n--- DB-ADV-01: Consulta individual por ID ---');
  const r1 = await httpRequest('GET', '/api/productos/5');
  console.log(`  HTTP ${r1.status} - ${r1.time.toFixed(1)} ms - ${r1.size} bytes`);

  // 2. Consulta conjunto pequeño (categorías)
  console.log('\n--- DB-ADV-02: Consulta conjunto pequeño (categorías) ---');
  const r2 = await httpRequest('GET', '/api/categorias');
  const cats = JSON.parse(r2.body);
  console.log(`  HTTP ${r2.status} - ${r2.time.toFixed(1)} ms - ${cats.length} registros - ${r2.size} bytes`);

  // 3. Consulta conjunto completo (todos los productos)
  console.log('\n--- DB-ADV-03: Consulta conjunto completo (productos) ---');
  const r3 = await httpRequest('GET', '/api/productos');
  const prods = JSON.parse(r3.body);
  console.log(`  HTTP ${r3.status} - ${r3.time.toFixed(1)} ms - ${prods.length} registros - ${r3.size} bytes`);

  // 4. Consulta con filtros
  console.log('\n--- DB-ADV-04: Consulta con filtro por categoría ---');
  const r4 = await httpRequest('GET', '/api/productos?categoria_id=6');
  const filtered = JSON.parse(r4.body);
  console.log(`  HTTP ${r4.status} - ${r4.time.toFixed(1)} ms - ${filtered.length} registros - ${r4.size} bytes`);

  // 5. Consulta con filtro de búsqueda
  console.log('\n--- DB-ADV-05: Consulta con búsqueda ILIKE ---');
  const r5 = await httpRequest('GET', '/api/productos?busqueda=CASA');
  const searched = JSON.parse(r5.body);
  console.log(`  HTTP ${r5.status} - ${r5.time.toFixed(1)} ms - ${searched.length} registros - ${r5.size} bytes`);

  // 6. Consultas repetidas (caché implícito del pool)
  console.log('\n--- DB-ADV-06: 5 consultas repetidas (misma query) ---');
  const repTimes = [];
  for (let i = 0; i < 5; i++) {
    const r = await httpRequest('GET', '/api/categorias');
    repTimes.push(r.time);
    console.log(`  Rep ${i + 1}: ${r.time.toFixed(1)} ms`);
  }
  const repS = stats(repTimes);
  console.log(`  Avg: ${repS.avg.toFixed(1)} ms | Min: ${repS.min.toFixed(1)} ms | Max: ${repS.max.toFixed(1)} ms`);

  return { r1, r2, r3, r4, r5, repTimes };
}

// ─── Fase 5: Pruebas de resiliencia ───
async function resilienceTests() {
  console.log('\n=== FASE 5: PRUEBAS DE RESILIENCIA ===');

  // RES-01: Solicitud a endpoint inexistente (simula pérdida parcial)
  console.log('\n--- RES-01: Endpoint inexistente ---');
  const r1 = await httpRequest('GET', '/api/noexiste');
  console.log(`  HTTP ${r1.status} - ${r1.time.toFixed(1)} ms`);
  console.log(`  Resultado: ${r1.status === 404 ? '✓ Error controlado (404)' : '✗ Respuesta inesperada'}`);

  // RES-03: Timeout test - Solicitud al servidor con timeout corto
  console.log('\n--- RES-03: Servidor sin respuesta (timeout) ---');
  try {
    // Intentar conectar a un puerto que no existe
    const url = new URL('/', 'http://localhost:39999');
    const p = new Promise((resolve, reject) => {
      const req = http.request(
        { hostname: 'localhost', port: 39999, path: '/', method: 'GET' },
        (res) => resolve(res)
      );
      req.setTimeout(2000, () => {
        req.destroy(new Error('Timeout controlado'));
      });
      req.on('error', (e) => reject(e));
      req.end();
    });
    const start = Date.now();
    await p;
  } catch (e) {
    const elapsed = Date.now();
    console.log(`  Error capturado: ${e.error || e.message}`);
    console.log(`  Resultado: ✓ Timeout controlado`);
  }

  // RES-04: Respuesta HTTP 500 (enviar datos inválidos para provocar error)
  console.log('\n--- RES-04: Provocar HTTP 500 ---');
  const r4 = await httpRequest('GET', '/api/productos/abc');
  console.log(`  HTTP ${r4.status} - ${r4.time.toFixed(1)} ms`);
  const body4 = JSON.parse(r4.body);
  console.log(`  Mensaje: ${body4.mensaje || 'N/A'}`);
  console.log(`  Resultado: ${r4.status === 500 ? '✓ Error controlado (500)' : r4.status === 404 ? '✓ Error controlado (404)' : '✗ Inesperado'}`);

  // RES-05: HTTP 401/403 - Sin token
  console.log('\n--- RES-05: HTTP 401 - Acceso sin token ---');
  const r5 = await httpRequest('POST', '/api/productos', {
    nombre: 'Test',
    precio: 10,
    stock: 1,
    categoria_id: 6,
  });
  console.log(`  HTTP ${r5.status} - ${r5.time.toFixed(1)} ms`);
  console.log(`  Resultado: ${r5.status === 401 || r5.status === 403 ? '✓ Autenticación requerida' : '✗ Falta validación'}`);

  // RES-05b: HTTP 403 - Token de cliente intentando crear producto
  console.log('\n--- RES-05b: HTTP 403 - Rol insuficiente ---');
  // Registrar un cliente temporal
  const regBody = {
    nombre: 'ClienteTemp',
    email: `ctemp_${Date.now()}@test.com`,
    password: 'Test1234',
    rol: 'cliente',
  };
  const regR = await httpRequest('POST', '/api/auth/registro', regBody);
  if (regR.status === 201) {
    const clientToken = JSON.parse(regR.body).token;
    const r5b = await httpRequest(
      'POST',
      '/api/productos',
      { nombre: 'Test', precio: 10, stock: 1, categoria_id: 6 },
      { Authorization: `Bearer ${clientToken}` }
    );
    console.log(`  HTTP ${r5b.status} - ${r5b.time.toFixed(1)} ms`);
    console.log(`  Resultado: ${r5b.status === 403 ? '✓ Permiso denegado (403)' : '✗ Falta validación de rol'}`);
  } else {
    console.log(`  No se pudo crear cliente temporal: HTTP ${regR.status}`);
  }

  // RES-06: Recuperación - Solicitar después de un error
  console.log('\n--- RES-06: Recuperación tras error ---');
  // Primero provocar un error
  await httpRequest('GET', '/api/productos/999999');
  // Luego verificar que el servidor sigue respondiendo
  const r6 = await httpRequest('GET', '/api/categorias');
  console.log(`  HTTP ${r6.status} - ${r6.time.toFixed(1)} ms`);
  console.log(`  Resultado: ${r6.status === 200 ? '✓ Servidor recuperado correctamente' : '✗ Servidor no se recuperó'}`);

  // RES-07: Reintento de escritura - Verificar idempotencia
  console.log('\n--- RES-07: Doble registro (idempotencia) ---');
  const dupEmail = `dup_${Date.now()}@test.com`;
  const dupBody = {
    nombre: 'DuplicadoTest',
    email: dupEmail,
    password: 'Test1234',
    rol: 'cliente',
  };
  const r7a = await httpRequest('POST', '/api/auth/registro', dupBody);
  const r7b = await httpRequest('POST', '/api/auth/registro', dupBody);
  console.log(`  Primer registro: HTTP ${r7a.status}`);
  console.log(`  Segundo registro (duplicado): HTTP ${r7b.status}`);
  console.log(`  Resultado: ${r7b.status === 400 ? '✓ Duplicado rechazado (UNIQUE constraint)' : '✗ Se creó registro duplicado'}`);

  // RES-08: Solicitud con payload inválido (respuesta tardía/incorrecta)
  console.log('\n--- RES-08: Payload malformado ---');
  const r8 = await httpRequest('POST', '/api/auth/login', 'esto no es json', {
    'Content-Type': 'application/json',
  });
  console.log(`  HTTP ${r8.status} - ${r8.time.toFixed(1)} ms`);
  console.log(`  Resultado: ${r8.status === 400 || r8.status === 500 ? '✓ Error manejado' : '✗ Sin manejo'}`);

  return { r1, r4, r5 };
}

// ─── Main ───
async function main() {
  console.log('╔══════════════════════════════════════════════════════════╗');
  console.log('║  PRÁCTICA 12 — Pruebas de Estrés y Resiliencia         ║');
  console.log('║  Proyecto INTERCELL                                     ║');
  console.log('╚══════════════════════════════════════════════════════════╝');

  // Login
  console.log('\n=== AUTENTICACIÓN ===');
  await login();
  console.log('Token obtenido ✓');

  // FASE 3: Estrés
  console.log('\n=== FASE 3: PRUEBAS DE ESTRÉS API ===');

  // Lectura: 1, 5, 10 usuarios concurrentes
  const readResults = {};
  readResults['1_user'] = await stressTestRead(1, 20);
  readResults['5_users'] = await stressTestRead(5, 50);
  readResults['10_users'] = await stressTestRead(10, 100);

  // Escritura: 1, 5, 10 usuarios concurrentes  
  const writeResults = {};
  writeResults['1_user'] = await stressTestWrite(1, 10);
  writeResults['5_users'] = await stressTestWrite(5, 25);
  writeResults['10_users'] = await stressTestWrite(10, 50);

  // Pregunta: ¿punto de saturación?
  console.log('\n--- ANÁLISIS DE SATURACIÓN ---');
  console.log(`  1 usuario  → Avg: ${readResults['1_user'].avg.toFixed(1)} ms, RPS: ${readResults['1_user'].rps.toFixed(1)}`);
  console.log(`  5 usuarios → Avg: ${readResults['5_users'].avg.toFixed(1)} ms, RPS: ${readResults['5_users'].rps.toFixed(1)}`);
  console.log(`  10 usuarios → Avg: ${readResults['10_users'].avg.toFixed(1)} ms, RPS: ${readResults['10_users'].rps.toFixed(1)}`);

  // FASE 4: BD avanzada
  const dbR = await dbTests();

  // FASE 5: Resiliencia
  const resR = await resilienceTests();

  console.log('\n╔══════════════════════════════════════════════════════════╗');
  console.log('║  PRUEBAS COMPLETADAS                                    ║');
  console.log('╚══════════════════════════════════════════════════════════╝');
}

main().catch((e) => {
  console.error('Error fatal:', e);
  process.exit(1);
});

