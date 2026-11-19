/**
 * PRÁCTICA 12 — Script de medición POST-OPTIMIZACIÓN
 * Compara el rendimiento del endpoint optimizado (paginación + campos selectivos)
 */

const http = require('http');

const BASE = 'http://localhost:3000';

function httpRequest(method, path) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, BASE);
    const opts = {
      hostname: url.hostname,
      port: url.port,
      path: url.pathname + url.search,
      method,
      headers: { 'Content-Type': 'application/json' },
    };
    const start = process.hrtime.bigint();
    const req = http.request(opts, (res) => {
      let data = '';
      res.on('data', (c) => (data += c));
      res.on('end', () => {
        const elapsed = Number(process.hrtime.bigint() - start) / 1e6;
        resolve({ status: res.statusCode, body: data, time: elapsed, size: Buffer.byteLength(data) });
      });
    });
    req.on('error', (e) => reject(e));
    req.setTimeout(10000, () => req.destroy(new Error('timeout')));
    req.end();
  });
}

function stats(times) {
  const sorted = [...times].sort((a, b) => a - b);
  const sum = sorted.reduce((a, b) => a + b, 0);
  const avg = sum / sorted.length;
  return {
    avg,
    min: sorted[0],
    max: sorted[sorted.length - 1],
    p90: sorted[Math.ceil(sorted.length * 0.9) - 1],
    p95: sorted[Math.ceil(sorted.length * 0.95) - 1],
  };
}

async function stressRead(concurrency, total, path) {
  const times = [];
  const errors = [];
  const codes = {};
  let completed = 0;

  const worker = async () => {
    while (completed < total) {
      completed++;
      try {
        const r = await httpRequest('GET', path);
        times.push(r.time);
        codes[r.status] = (codes[r.status] || 0) + 1;
      } catch (e) {
        errors.push(e);
      }
    }
  };

  const start = Date.now();
  await Promise.all(Array.from({ length: concurrency }, () => worker()));
  const totalTime = (Date.now() - start) / 1000;

  const s = stats(times);
  const rps = times.length / totalTime;
  return { rps, ...s, errPct: (errors.length / total) * 100, codes, totalTime, sampleSize: times[0] ? Buffer.byteLength(JSON.stringify('')) : 0 };
}

async function main() {
  console.log('╔══════════════════════════════════════════════════╗');
  console.log('║  POST-OPTIMIZACIÓN: Mediciones comparativas     ║');
  console.log('╚══════════════════════════════════════════════════╝');

  // Medición del endpoint paginado
  console.log('\n=== ENDPOINT OPTIMIZADO: GET /api/productos?page=1&limit=20 ===');

  // Warm up
  await httpRequest('GET', '/api/productos?page=1&limit=20');

  // Verificar respuesta paginada
  const sample = await httpRequest('GET', '/api/productos?page=1&limit=20');
  console.log(`\n--- Verificación de paginación ---`);
  console.log(`  HTTP ${sample.status} - ${sample.time.toFixed(1)} ms - ${sample.size} bytes`);
  const parsed = JSON.parse(sample.body);
  console.log(`  data: ${parsed.data ? parsed.data.length : 'N/A'} registros`);
  console.log(`  pagination: ${JSON.stringify(parsed.pagination || 'N/A')}`);
  console.log(`  Campos por registro: ${parsed.data && parsed.data[0] ? Object.keys(parsed.data[0]).join(', ') : 'N/A'}`);

  // Cache-Control header verification
  console.log(`\n--- Verificación de Cache-Control ---`);
  const cacheTest = await new Promise((resolve) => {
    const req = http.request({ hostname: 'localhost', port: 3000, path: '/api/productos?page=1&limit=20', method: 'GET' }, (res) => {
      let data = '';
      res.on('data', c => data += c);
      res.on('end', () => resolve({ cacheControl: res.headers['cache-control'] }));
    });
    req.end();
  });
  console.log(`  Cache-Control: ${cacheTest.cacheControl || 'No establecido'}`);

  // Estrés con 1, 5, 10 usuarios
  console.log('\n--- Estrés LECTURA (paginado) ---');
  for (const c of [1, 5, 10]) {
    const r = await stressRead(c, c * 20, '/api/productos?page=1&limit=20');
    console.log(`  ${c} usuario(s): Avg=${r.avg.toFixed(1)}ms, Min=${r.min.toFixed(1)}ms, Max=${r.max.toFixed(1)}ms, P90=${r.p90.toFixed(1)}ms, P95=${r.p95.toFixed(1)}ms, RPS=${r.rps.toFixed(1)}, Err=${r.errPct.toFixed(1)}%`);
  }

  // Cold start test
  console.log('\n--- Cold start eliminado (pool keep-alive) ---');
  const coldTimes = [];
  for (let i = 0; i < 5; i++) {
    const r = await httpRequest('GET', '/api/categorias');
    coldTimes.push(r.time);
    console.log(`  Req ${i+1}: ${r.time.toFixed(1)} ms`);
  }
  const cs = stats(coldTimes);
  console.log(`  Avg: ${cs.avg.toFixed(1)} ms (antes cold start era ~130ms)`);

  // DB query time for productos with pagination
  console.log('\n--- Consulta DB paginada vs sin paginar ---');
  const paginated = await httpRequest('GET', '/api/productos?page=1&limit=2');
  console.log(`  Paginada (limit=2): ${paginated.time.toFixed(1)} ms - ${paginated.size} bytes`);
  const full = await httpRequest('GET', '/api/productos?page=1&limit=1000');
  console.log(`  Sin limite (limit=1000): ${full.time.toFixed(1)} ms - ${full.size} bytes`);

  console.log('\n╔══════════════════════════════════════════════════╗');
  console.log('║  MEDICIONES POST-OPTIMIZACIÓN COMPLETADAS       ║');
  console.log('╚══════════════════════════════════════════════════╝');
}

main().catch(e => { console.error('Error:', e); process.exit(1); });

