require('dotenv').config();
const express = require('express');
const compression = require('compression');
const fs = require('fs');
const path = require('path');
const multer = require('multer');
const ExcelJS = require('exceljs');
const { htmlEtiqueta } = require('./etiqueta');
const { buscarCodigoPostal, completarUbicaciones } = require('./codigo_postal');
const { pool } = require('./db');
const {
  hashPassword,
  verifyPassword,
  formatNumeroAlbaran,
  mapAlbaranRow,
  mapEvidenciaRow,
  mapUsuarioRow,
  requireApiKey,
  esImagenSegura,
} = require('./utils');
const { seedUsuarios } = require('./seed');
const {
  ESTADOS,
  TIPOS_EVIDENCIA,
  texto,
  validarAltaOficina,
  crearAlbaran,
  mapearFilaExcel,
  normalizarAlta,
} = require('./albaranes');

const crypto = require('crypto');

const app = express();
const PORT = process.env.PORT || 3000;
const COOKIE_SESION = 'sesion_albaran';
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 8 * 1024 * 1024 },
});

app.use(compression());
app.use(express.json({ limit: '12mb' }));
app.use(express.static(path.join(__dirname, '..', 'public')));
const movilDir = path.join(__dirname, '..', '..', 'build', 'web');
app.use('/movil', express.static(movilDir));

for (const method of ['get', 'post', 'patch']) {
  const original = app[method].bind(app);
  app[method] = (ruta, ...handlers) => original(
    ruta,
    ...handlers.map((handler) => {
      if (handler.length === 4) return handler;
      return (req, res, next) => Promise.resolve(handler(req, res, next)).catch(next);
    }),
  );
}

const intentosLogin = new Map();

function claveIntento(req, usuario) {
  return `${req.ip || 'local'}|${String(usuario || '').trim().toUpperCase()}`;
}

function loginBloqueado(req, usuario) {
  const clave = claveIntento(req, usuario);
  const actual = intentosLogin.get(clave);
  if (!actual) return false;
  if (Date.now() > actual.hasta) {
    intentosLogin.delete(clave);
    return false;
  }
  return actual.fallos >= 5;
}

function registrarFalloLogin(req, usuario) {
  const clave = claveIntento(req, usuario);
  const actual = intentosLogin.get(clave) || { fallos: 0, hasta: Date.now() + 15 * 60 * 1000 };
  actual.fallos += 1;
  actual.hasta = Date.now() + 15 * 60 * 1000;
  intentosLogin.set(clave, actual);
}

function limpiarIntentos(req, usuario) {
  intentosLogin.delete(claveIntento(req, usuario));
}

function esRutaFacturacion(req) {
  return req.path.startsWith('/api/albaranes/pendientes/')
    || req.path.startsWith('/api/albaranes/cliente/')
    || req.path === '/api/albaranes/facturar';
}

function leerCookie(req, nombre) {
  const cabecera = req.headers.cookie || '';
  for (const parte of cabecera.split(';')) {
    const [clave, ...resto] = parte.trim().split('=');
    if (clave === nombre) {
      try {
        return decodeURIComponent(resto.join('='));
      } catch (_) {
        return null;
      }
    }
  }
  return null;
}

function extraerToken(req) {
  const auth = req.headers.authorization || '';
  if (auth.toLowerCase().startsWith('bearer ')) {
    return auth.slice(7).trim();
  }
  return leerCookie(req, COOKIE_SESION);
}

function cookieSesion(token, maxAge) {
  return `${COOKIE_SESION}=${encodeURIComponent(token)}; HttpOnly; Path=/; SameSite=Lax; Max-Age=${maxAge}`;
}

app.use((req, res, next) => {
  if (!['POST', 'PATCH', 'PUT', 'DELETE'].includes(req.method)) return next();
  const sitio = req.get('sec-fetch-site');
  if (sitio && sitio !== 'same-origin' && sitio !== 'none') {
    return res.status(403).json({ error: 'Origen no permitido' });
  }
  next();
});

app.use(async (req, res, next) => {
  if (!req.path.startsWith('/api/')) return next();
  if (
    req.path === '/api/health'
    || req.path === '/api/auth/login'
    || req.path === '/api/auth/estado'
    || req.path === '/api/auth/alta-inicial'
  ) {
    return next();
  }

  const apiKey = process.env.API_KEY;
  if (apiKey && req.headers['x-api-key'] === apiKey && esRutaFacturacion(req)) {
    req.usuario = { rol: 'facturacion' };
    return next();
  }

  try {
    const token = extraerToken(req);
    if (!token) {
      return res.status(401).json({ error: 'Inicia sesión para continuar' });
    }
    const result = await pool.query(
      `SELECT u.id, u.numero_mensajero, u.nombre, u.rol
       FROM sesiones s
       JOIN usuarios u ON u.id = s.usuario_id
       WHERE s.token = $1 AND s.expira_en > NOW()`,
      [token],
    );
    if (!result.rows[0]) {
      return res.status(401).json({ error: 'Sesión no válida' });
    }
    req.usuario = result.rows[0];
    req.tokenSesion = token;
    if (req.path.startsWith('/api/usuarios') && req.usuario.rol !== 'administrador') {
      return res.status(403).json({ error: 'Solo un administrador puede gestionar usuarios' });
    }
    next();
  } catch (error) {
    next(error);
  }
});

async function initSchema() {
  const sqlPath = path.join(__dirname, '..', 'sql', 'schema.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  await pool.query(sql);

  await seedUsuarios(pool);
}

async function obtenerAlbaranPorId(id) {
  const result = await pool.query('SELECT * FROM albaranes WHERE id = $1', [id]);
  return result.rows[0] || null;
}

async function obtenerAlbaranPorNumero(numero) {
  const result = await pool.query(
    'SELECT * FROM albaranes WHERE numero_albaran = $1',
    [String(numero).trim().toUpperCase()],
  );
  return result.rows[0] || null;
}

function puedeVerAlbaran(usuario, row) {
  if (!usuario || !row) return false;
  if (usuario.rol === 'administrador' || usuario.rol === 'facturacion') return true;
  return Number(row.repartidor_id) === Number(usuario.id);
}

function rechazarSiNoPuedeVer(req, res, row) {
  if (!row) {
    res.status(404).json({ error: 'Albarán no encontrado' });
    return true;
  }
  if (!puedeVerAlbaran(req.usuario, row)) {
    res.status(403).json({ error: 'Este servicio no está asignado a tu usuario' });
    return true;
  }
  return false;
}

async function listarEvidencias(albaranId, incluirImagen = true) {
  const result = await pool.query(
    `SELECT * FROM albaran_evidencias
     WHERE albaran_id = $1
     ORDER BY creado_en DESC`,
    [albaranId],
  );
  return result.rows.map((row) => mapEvidenciaRow(row, { incluirImagen }));
}

function extraerNumeroAlbaran(valor) {
  const textoValor = String(valor || '').trim().toUpperCase();
  const coincidencia = textoValor.match(/ALB-\d{8}/);
  return coincidencia ? coincidencia[0] : textoValor;
}

function escaparHtml(valor) {
  return String(valor ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

app.get('/api/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, service: 'albaran-paquetes-api' });
  } catch (_e) {
    res.status(503).json({ ok: false, error: 'Servicio no disponible' });
  }
});

app.get('/api/auth/estado', async (_req, res) => {
  const count = await pool.query('SELECT COUNT(*)::int AS n FROM usuarios');
  res.json({ necesita_alta: count.rows[0].n === 0 });
});

app.post('/api/auth/alta-inicial', async (req, res) => {
  const { numero_mensajero, nombre, password } = req.body || {};
  const usuario = String(numero_mensajero || '').trim();
  const nombreLimpio = String(nombre || '').trim();
  const clave = String(password || '');
  if (!usuario || !nombreLimpio || clave.length < 8) {
    return res.status(400).json({
      error: 'Indica usuario, nombre y una contraseña de al menos 8 caracteres',
    });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('LOCK TABLE usuarios IN SHARE ROW EXCLUSIVE MODE');
    const count = await client.query('SELECT COUNT(*)::int AS n FROM usuarios');
    if (count.rows[0].n > 0) {
      await client.query('ROLLBACK');
      return res.status(409).json({ error: 'La oficina ya tiene un administrador' });
    }
    const creado = await client.query(
      `INSERT INTO usuarios (numero_mensajero, nombre, password_hash, rol)
       VALUES ($1, $2, $3, 'administrador')
       RETURNING id, numero_mensajero, nombre, rol`,
      [usuario, nombreLimpio, hashPassword(clave)],
    );
    await client.query('COMMIT');
    const row = creado.rows[0];
    const token = crypto.randomBytes(32).toString('hex');
    await pool.query(
      `INSERT INTO sesiones (token, usuario_id, expira_en)
       VALUES ($1, $2, NOW() + INTERVAL '7 days')`,
      [token, row.id],
    );
    res.setHeader('Set-Cookie', cookieSesion(token, 7 * 24 * 60 * 60));
    res.status(201).json({ ...mapUsuarioRow(row), token });
  } catch (error) {
    await client.query('ROLLBACK');
    if (error.code === '23505') {
      return res.status(409).json({ error: 'Ese usuario ya existe' });
    }
    throw error;
  } finally {
    client.release();
  }
});

app.post('/api/auth/login', async (req, res) => {
  const { numero_mensajero, password } = req.body || {};
  if (!numero_mensajero || !password) {
    return res.status(400).json({ error: 'Credenciales requeridas' });
  }
  if (loginBloqueado(req, numero_mensajero)) {
    return res.status(429).json({ error: 'Demasiados intentos. Espera unos minutos.' });
  }
  const result = await pool.query(
    'SELECT * FROM usuarios WHERE numero_mensajero = $1',
    [String(numero_mensajero).trim()],
  );
  if (result.rows.length === 0) {
    registrarFalloLogin(req, numero_mensajero);
    return res.status(401).json({ error: 'Usuario o contraseña incorrectos' });
  }
  const row = result.rows[0];
  if (!verifyPassword(password, row.password_hash)) {
    registrarFalloLogin(req, numero_mensajero);
    return res.status(401).json({ error: 'Usuario o contraseña incorrectos' });
  }
  limpiarIntentos(req, numero_mensajero);
  if (!String(row.password_hash).startsWith('scrypt$')) {
    await pool.query('UPDATE usuarios SET password_hash = $1 WHERE id = $2', [
      hashPassword(password),
      row.id,
    ]);
  }
  const token = crypto.randomBytes(32).toString('hex');
  await pool.query(
    `INSERT INTO sesiones (token, usuario_id, expira_en)
     VALUES ($1, $2, NOW() + INTERVAL '7 days')`,
    [token, row.id],
  );
  res.setHeader('Set-Cookie', cookieSesion(token, 7 * 24 * 60 * 60));
  res.json({ ...mapUsuarioRow(row), token });
});

app.post('/api/auth/logout', async (req, res) => {
  if (req.tokenSesion) {
    await pool.query('DELETE FROM sesiones WHERE token = $1', [req.tokenSesion]);
  }
  res.setHeader('Set-Cookie', cookieSesion('', 0));
  res.json({ ok: true });
});

app.get('/api/usuarios', async (_req, res) => {
  const result = await pool.query(
    'SELECT id, numero_mensajero, nombre, rol FROM usuarios ORDER BY numero_mensajero',
  );
  res.json(result.rows.map(mapUsuarioRow));
});

app.post('/api/usuarios', async (req, res) => {
  const { numero_mensajero, nombre, password, rol } = req.body;
  if (!numero_mensajero || !nombre || !password || !rol) {
    return res.status(400).json({ error: 'Datos incompletos' });
  }
  if (!['administrador', 'mensajero'].includes(rol) || String(password).length < 4) {
    return res.status(400).json({ error: 'Rol o contraseña no válidos' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO usuarios (numero_mensajero, nombre, password_hash, rol)
       VALUES ($1, $2, $3, $4)
       RETURNING id, numero_mensajero, nombre, rol`,
      [
        String(numero_mensajero).trim(),
        String(nombre).trim(),
        hashPassword(password),
        rol,
      ],
    );
    res.status(201).json(mapUsuarioRow(result.rows[0]));
  } catch (e) {
    if (e.code === '23505') {
      return res.status(409).json({ error: 'El número de mensajero ya existe' });
    }
    throw e;
  }
});

app.get('/api/codigos-postales/:codigo', async (req, res) => {
  const resultado = await buscarCodigoPostal(req.params.codigo);
  if (!resultado.localidad && !resultado.ciudad) {
    return res.status(404).json({ error: 'No se encontró la localidad de ese código postal' });
  }
  res.json(resultado);
});

app.get('/api/albaranes/siguiente-numero', async (_req, res) => {
  const seq = await pool.query(
    'SELECT ultimo_numero, prefijo FROM secuencia_albaran WHERE id = 1',
  );
  const { ultimo_numero, prefijo } = seq.rows[0];
  res.json({
    numero: formatNumeroAlbaran(prefijo, ultimo_numero + 1),
  });
});

app.get('/api/albaranes/plantilla-excel', async (_req, res) => {
  const libro = new ExcelJS.Workbook();
  const hoja = libro.addWorksheet('Entregas');
  hoja.columns = [
    { header: 'remitente_nombre', width: 24 },
    { header: 'remitente_direccion', width: 32 },
    { header: 'remitente_codigo_postal', width: 22 },
    { header: 'remitente_localidad', width: 22 },
    { header: 'remitente_ciudad', width: 20 },
    { header: 'remitente_telefono', width: 20 },
    { header: 'remitente_correo', width: 28 },
    { header: 'destinatario_nombre', width: 24 },
    { header: 'destinatario_direccion', width: 32 },
    { header: 'destinatario_codigo_postal', width: 24 },
    { header: 'destinatario_localidad', width: 22 },
    { header: 'destinatario_ciudad', width: 20 },
    { header: 'destinatario_telefono', width: 22 },
    { header: 'destinatario_correo', width: 28 },
    { header: 'numero_bultos', width: 14 },
    { header: 'numero_referencia', width: 20 },
    { header: 'tipo_servicio', width: 16 },
    { header: 'tipo_paquete', width: 16 },
    { header: 'incidencia', width: 28 },
    { header: 'numero_visitas', width: 16 },
    { header: 'peso', width: 12 },
  ];
  hoja.addRow([
    'Pulidos Express',
    'Calle Almacén 12',
    '28001',
    'Madrid',
    'Madrid',
    '910000000',
    'envios@pulidosexpress.es',
    'María López',
    'Calle Mayor 8, 3ºB',
    '28013',
    'Madrid',
    'Madrid',
    '600123123',
    'maria@email.com',
    1,
    'PED-1001',
    'normal24',
    'local',
    '',
    0,
    '1KG',
  ]);
  hoja.getRow(1).font = { bold: true };

  res.setHeader(
    'Content-Type',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
  res.setHeader(
    'Content-Disposition',
    'attachment; filename="plantilla-entregas.xlsx"',
  );
  await libro.xlsx.write(res);
  res.end();
});

app.get('/api/albaranes', async (req, res) => {
  const limite = Math.min(parseInt(req.query.limite || '200', 10), 500);
  const busqueda = texto(req.query.q, 120);
  const params = [];
  const condiciones = [];
  if (req.usuario.rol === 'mensajero') {
    params.push(req.usuario.id);
    condiciones.push(`repartidor_id = $${params.length}`);
  }
  if (busqueda) {
    params.push(`%${busqueda}%`);
    condiciones.push(`(
      numero_albaran ILIKE $${params.length}
      OR numero_cliente ILIKE $${params.length}
      OR numero_referencia ILIKE $${params.length}
      OR COALESCE(destinatario_nombre, nombre_destinatario, '') ILIKE $${params.length}
      OR COALESCE(remitente_nombre, '') ILIKE $${params.length}
      OR COALESCE(destinatario_telefono, '') ILIKE $${params.length}
      OR COALESCE(repartidor_nombre, '') ILIKE $${params.length}
    )`);
  }
  const where = condiciones.length ? `WHERE ${condiciones.join(' AND ')}` : '';
  params.push(limite);
  const result = await pool.query(
    `SELECT * FROM albaranes ${where}
     ORDER BY fecha_creacion DESC
     LIMIT $${params.length}`,
    params,
  );
  res.json(result.rows.map((row) => mapAlbaranRow(row, { incluirImagenes: false })));
});

app.get('/api/albaranes/pendientes/:numeroCliente', requireApiKey, async (req, res) => {
  const result = await pool.query(
    `SELECT * FROM albaranes
     WHERE numero_cliente = $1 AND facturado = FALSE
     ORDER BY fecha_creacion ASC`,
    [req.params.numeroCliente],
  );
  res.json(result.rows.map(mapAlbaranRow));
});

app.get('/api/albaranes/cliente/:numeroCliente', requireApiKey, async (req, res) => {
  const result = await pool.query(
    `SELECT * FROM albaranes WHERE numero_cliente = $1 ORDER BY fecha_creacion DESC`,
    [req.params.numeroCliente],
  );
  res.json(result.rows.map(mapAlbaranRow));
});

app.get('/api/albaranes/numero/:numero', async (req, res) => {
  const numero = extraerNumeroAlbaran(req.params.numero);
  const row = await obtenerAlbaranPorNumero(numero);
  if (rechazarSiNoPuedeVer(req, res, row)) return;
  const evidencias = await listarEvidencias(row.id, true);
  res.json({ ...mapAlbaranRow(row), evidencias });
});

app.post('/api/albaranes/importar', upload.single('archivo'), async (req, res) => {
  if (!req.file) {
    return res.status(400).json({ error: 'Adjunta un archivo Excel (.xlsx)' });
  }

  const libro = new ExcelJS.Workbook();
  await libro.xlsx.load(req.file.buffer);
  const hoja = libro.worksheets[0];
  if (!hoja) {
    return res.status(400).json({ error: 'El Excel no tiene hojas' });
  }

  const cabeceras = [];
  hoja.getRow(1).eachCell((celda, col) => {
    cabeceras[col] = String(celda.value || '').trim();
  });

  const creados = [];
  const errores = [];
  const usuario = {
    usuario_id: req.body.usuario_id || null,
    usuario_numero: req.body.usuario_numero || null,
    usuario_nombre: req.body.usuario_nombre || null,
    usuario_rol: req.body.usuario_rol || null,
  };

  for (let i = 2; i <= hoja.rowCount; i += 1) {
    const fila = hoja.getRow(i);
    const bruto = {};
    let vacia = true;
    cabeceras.forEach((cabecera, col) => {
      if (!cabecera) return;
      const valor = fila.getCell(col).value;
      const plano = valor && typeof valor === 'object' && valor.text
        ? valor.text
        : valor;
      if (plano != null && String(plano).trim() !== '') vacia = false;
      bruto[cabecera] = plano;
    });
    if (vacia) continue;

    const datos = { ...mapearFilaExcel(bruto), ...usuario, origen: 'excel' };
    const faltan = validarAltaOficina(normalizarAlta(datos));
    if (faltan.length) {
      errores.push({ fila: i, error: `Faltan: ${faltan.join(', ')}` });
      continue;
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      const creado = await crearAlbaran(client, datos);
      await client.query('COMMIT');
      creados.push(mapAlbaranRow(creado, { incluirImagenes: false }));
    } catch (e) {
      await client.query('ROLLBACK');
      errores.push({ fila: i, error: e.message });
    } finally {
      client.release();
    }
  }

  res.status(201).json({
    creados: creados.length,
    errores,
    albaranes: creados,
  });
});

app.post('/api/albaranes', async (req, res) => {
  const datos = normalizarAlta(req.body);
  if (datos.origen === 'oficina' || datos.origen === 'excel') {
    const faltan = validarAltaOficina(datos);
    if (faltan.length) {
      return res.status(400).json({ error: `Faltan: ${faltan.join(', ')}` });
    }
  } else if (!req.body.numero_cliente || !req.body.numero_referencia || !req.body.numero_bultos) {
    return res.status(400).json({ error: 'Datos incompletos' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const creado = await crearAlbaran(client, {
      ...req.body,
      origen: req.body.origen || 'movil',
    });
    let fila = creado;
    if (req.usuario.rol === 'mensajero') {
      const asignado = await client.query(
        `UPDATE albaranes SET
          repartidor_id = $2,
          repartidor_numero = $3,
          repartidor_nombre = $4,
          fecha_asignacion = NOW(),
          estado = CASE WHEN estado = 'pendiente' THEN 'en_reparto' ELSE estado END
         WHERE id = $1
         RETURNING *`,
        [creado.id, req.usuario.id, req.usuario.numero_mensajero, req.usuario.nombre],
      );
      fila = asignado.rows[0];
    }
    await client.query('COMMIT');
    res.status(201).json(mapAlbaranRow(fila));
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
});

app.patch('/api/albaranes/:id/asignar', async (req, res) => {
  if (req.usuario.rol !== 'administrador') {
    return res.status(403).json({ error: 'Solo un administrador puede asignar servicios' });
  }
  const id = parseInt(req.params.id, 10);
  if (!Number.isFinite(id)) {
    return res.status(400).json({ error: 'Identificador no válido' });
  }
  const actual = await obtenerAlbaranPorId(id);
  if (!actual) {
    return res.status(404).json({ error: 'Albarán no encontrado' });
  }

  const repartidorId = req.body.repartidor_id;
  if (repartidorId == null || repartidorId === '') {
    const result = await pool.query(
      `UPDATE albaranes SET
        repartidor_id = NULL,
        repartidor_numero = NULL,
        repartidor_nombre = NULL,
        fecha_asignacion = NULL
       WHERE id = $1
       RETURNING *`,
      [id],
    );
    return res.json(mapAlbaranRow(result.rows[0]));
  }

  const mensajero = await pool.query(
    `SELECT id, numero_mensajero, nombre, rol
     FROM usuarios WHERE id = $1`,
    [repartidorId],
  );
  if (!mensajero.rows[0] || mensajero.rows[0].rol !== 'mensajero') {
    return res.status(400).json({ error: 'Elige un usuario con rol de mensajero' });
  }

  const estado = actual.estado === 'pendiente' ? 'en_reparto' : actual.estado;
  const result = await pool.query(
    `UPDATE albaranes SET
      repartidor_id = $2,
      repartidor_numero = $3,
      repartidor_nombre = $4,
      fecha_asignacion = NOW(),
      estado = $5
     WHERE id = $1
     RETURNING *`,
    [
      id,
      mensajero.rows[0].id,
      mensajero.rows[0].numero_mensajero,
      mensajero.rows[0].nombre,
      estado,
    ],
  );
  res.json(mapAlbaranRow(result.rows[0]));
});

app.patch('/api/albaranes/facturar', requireApiKey, async (req, res) => {
  const { ids } = req.body;
  if (!Array.isArray(ids) || ids.length === 0) {
    return res.status(400).json({ error: 'Se requiere lista de ids' });
  }
  const result = await pool.query(
    `UPDATE albaranes SET facturado = TRUE
     WHERE id = ANY($1::int[]) AND facturado = FALSE
     RETURNING id`,
    [ids],
  );
  res.json({ actualizados: result.rowCount, ids: result.rows.map((r) => r.id) });
});

app.get('/api/albaranes/:id', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!Number.isFinite(id)) {
    return res.status(400).json({ error: 'Identificador no válido' });
  }
  const row = await obtenerAlbaranPorId(id);
  if (rechazarSiNoPuedeVer(req, res, row)) return;
  const evidencias = await listarEvidencias(row.id, true);
  res.json({ ...mapAlbaranRow(row), evidencias });
});

app.patch('/api/albaranes/:id', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const actual = await obtenerAlbaranPorId(id);
  if (rechazarSiNoPuedeVer(req, res, actual)) return;

  const incidencia = req.body.incidencia !== undefined
    ? texto(req.body.incidencia, 2000)
    : actual.incidencia;
  const numeroVisitas = req.body.numero_visitas !== undefined
    ? Math.max(0, parseInt(req.body.numero_visitas, 10) || 0)
    : actual.numero_visitas;
  const estado = ESTADOS.has(req.body.estado) ? req.body.estado : actual.estado;
  if (req.body.firma_destinatario && !esImagenSegura(req.body.firma_destinatario)) {
    return res.status(400).json({ error: 'La firma no es una imagen válida' });
  }
  if (req.body.foto_documento && !esImagenSegura(req.body.foto_documento)) {
    return res.status(400).json({ error: 'El documento no es una imagen válida' });
  }
  const firma = req.body.firma_destinatario !== undefined
    ? req.body.firma_destinatario
    : actual.firma_destinatario;
  const documento = req.body.foto_documento !== undefined
    ? req.body.foto_documento
    : actual.foto_documento;
  const nombreDestinatario = req.body.nombre_destinatario !== undefined
    ? texto(req.body.nombre_destinatario, 200)
    : actual.nombre_destinatario;
  const idDestinatario = req.body.id_destinatario !== undefined
    ? texto(req.body.id_destinatario, 100)
    : actual.id_destinatario;
  const peso = req.body.peso !== undefined
    ? texto(req.body.peso, 40)
    : actual.peso;

  const result = await pool.query(
    `UPDATE albaranes SET
      incidencia = $2,
      numero_visitas = $3,
      estado = $4::varchar,
      firma_destinatario = $5,
      foto_documento = $6,
      nombre_destinatario = COALESCE($7, nombre_destinatario),
      id_destinatario = COALESCE($8, id_destinatario),
      peso = $9,
      fecha_incidencia = CASE
        WHEN $4::text = 'incidencia' AND (estado IS DISTINCT FROM 'incidencia' OR fecha_incidencia IS NULL) THEN NOW()
        ELSE fecha_incidencia
      END,
      fecha_entrega = CASE
        WHEN $4::text = 'entregado' AND (estado IS DISTINCT FROM 'entregado' OR fecha_entrega IS NULL) THEN NOW()
        ELSE fecha_entrega
      END
     WHERE id = $1
     RETURNING *`,
    [
      id,
      incidencia,
      numeroVisitas,
      estado,
      firma,
      documento,
      nombreDestinatario,
      idDestinatario,
      peso,
    ],
  );
  res.json(mapAlbaranRow(result.rows[0]));
});

app.post('/api/albaranes/:id/visita', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const actual = await obtenerAlbaranPorId(id);
  if (rechazarSiNoPuedeVer(req, res, actual)) return;

  const incidencia = req.body.incidencia !== undefined
    ? texto(req.body.incidencia, 2000)
    : actual.incidencia;
  const estado = ESTADOS.has(req.body.estado)
    ? req.body.estado
    : (incidencia ? 'incidencia' : actual.estado);

  const result = await pool.query(
    `UPDATE albaranes SET
      numero_visitas = COALESCE(numero_visitas, 0) + 1,
      incidencia = $2,
      estado = $3::varchar,
      fecha_incidencia = CASE
        WHEN $3::text = 'incidencia' AND (estado IS DISTINCT FROM 'incidencia' OR fecha_incidencia IS NULL) THEN NOW()
        ELSE fecha_incidencia
      END,
      fecha_entrega = CASE
        WHEN $3::text = 'entregado' AND (estado IS DISTINCT FROM 'entregado' OR fecha_entrega IS NULL) THEN NOW()
        ELSE fecha_entrega
      END
     WHERE id = $1
     RETURNING *`,
    [id, incidencia, estado],
  );
  res.json(mapAlbaranRow(result.rows[0]));
});

app.post('/api/albaranes/:id/evidencias', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const actual = await obtenerAlbaranPorId(id);
  if (rechazarSiNoPuedeVer(req, res, actual)) return;
  const tipo = String(req.body.tipo || '').trim();
  const imagen = req.body.imagen;
  if (!TIPOS_EVIDENCIA.has(tipo) || !esImagenSegura(imagen)) {
    return res.status(400).json({ error: 'Indica tipo e imagen válida de la evidencia' });
  }

  const result = await pool.query(
    `INSERT INTO albaran_evidencias (
      albaran_id, tipo, imagen, nota, usuario_id, usuario_numero, usuario_nombre
    ) VALUES ($1,$2,$3,$4,$5,$6,$7)
    RETURNING *`,
    [
      id,
      tipo,
      imagen,
      texto(req.body.nota, 300),
      req.body.usuario_id || null,
      texto(req.body.usuario_numero, 50),
      texto(req.body.usuario_nombre, 200),
    ],
  );

  if (tipo === 'firma') {
    await pool.query(
      'UPDATE albaranes SET firma_destinatario = $2 WHERE id = $1',
      [id, imagen],
    );
  }
  if (tipo === 'documento') {
    await pool.query(
      'UPDATE albaranes SET foto_documento = $2 WHERE id = $1',
      [id, imagen],
    );
  }

  res.status(201).json(mapEvidenciaRow(result.rows[0]));
});

function numeroFinito(valor) {
  const n = Number(valor);
  return Number.isFinite(n) ? n : null;
}

async function mensajeroTieneRepartoActivo(usuarioId) {
  const result = await pool.query(
    `SELECT 1 FROM albaranes
     WHERE repartidor_id = $1 AND estado IN ('en_reparto', 'incidencia')
     LIMIT 1`,
    [usuarioId],
  );
  return Boolean(result.rows[0]);
}

app.get('/api/seguimiento/estado', async (req, res) => {
  if (req.usuario.rol !== 'mensajero') {
    return res.json({ activo: false, servicios: 0 });
  }
  const result = await pool.query(
    `SELECT COUNT(*)::int AS servicios FROM albaranes
     WHERE repartidor_id = $1 AND estado IN ('en_reparto', 'incidencia')`,
    [req.usuario.id],
  );
  const servicios = result.rows[0].servicios;
  res.json({ activo: servicios > 0, servicios });
});

app.post('/api/seguimiento/posicion', async (req, res) => {
  if (req.usuario.rol !== 'mensajero') {
    return res.status(403).json({ error: 'Solo un mensajero puede enviar su ubicación' });
  }
  const latitud = numeroFinito(req.body.latitud);
  const longitud = numeroFinito(req.body.longitud);
  const precision = numeroFinito(req.body.precision_metros);
  if (latitud == null || longitud == null || latitud < -90 || latitud > 90 || longitud < -180 || longitud > 180) {
    return res.status(400).json({ error: 'La ubicación no es válida' });
  }
  if (!(await mensajeroTieneRepartoActivo(req.usuario.id))) {
    return res.status(409).json({ error: 'No hay servicios en reparto para seguir' });
  }

  const insert = await pool.query(
    `INSERT INTO posiciones_mensajero (usuario_id, latitud, longitud, precision_metros)
     VALUES ($1, $2, $3, $4)
     RETURNING id, usuario_id, latitud, longitud, precision_metros, creado_en`,
    [req.usuario.id, latitud, longitud, precision],
  );
  await pool.query(
    `DELETE FROM posiciones_mensajero
     WHERE usuario_id = $1
       AND id NOT IN (
         SELECT id FROM posiciones_mensajero
         WHERE usuario_id = $1
         ORDER BY creado_en DESC
         LIMIT 200
       )`,
    [req.usuario.id],
  );
  res.status(201).json(insert.rows[0]);
});

app.get('/api/albaranes/:id/seguimiento', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const row = await obtenerAlbaranPorId(id);
  if (rechazarSiNoPuedeVer(req, res, row)) return;

  if (!row.repartidor_id) {
    return res.json({
      activo: false,
      mensajero: null,
      ultima: null,
      recorrido: [],
    });
  }

  const ultima = await pool.query(
    `SELECT latitud, longitud, precision_metros, creado_en
     FROM posiciones_mensajero
     WHERE usuario_id = $1
     ORDER BY creado_en DESC
     LIMIT 1`,
    [row.repartidor_id],
  );
  const recorrido = await pool.query(
    `SELECT latitud, longitud, creado_en
     FROM posiciones_mensajero
     WHERE usuario_id = $1
     ORDER BY creado_en DESC
     LIMIT 80`,
    [row.repartidor_id],
  );

  res.json({
    activo: ['en_reparto', 'incidencia'].includes(row.estado),
    mensajero: {
      id: row.repartidor_id,
      nombre: row.repartidor_nombre,
      numero: row.repartidor_numero,
    },
    ultima: ultima.rows[0] || null,
    recorrido: recorrido.rows.reverse(),
  });
});

app.get('/api/albaranes/:id/etiqueta', async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const row = await obtenerAlbaranPorId(id);
  if (!row) {
    return res.status(404).send('Albarán no encontrado');
  }
  if (!puedeVerAlbaran(req.usuario, row)) {
    return res.status(403).send('Este servicio no está asignado a tu usuario');
  }

  await completarUbicaciones(row);
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.send(await htmlEtiqueta(row));
});

app.get(['/movil', '/movil/*'], (req, res, next) => {
  const indexMovil = path.join(movilDir, 'index.html');
  if (!fs.existsSync(indexMovil)) {
    return res.status(404).send('La app móvil web no está compilada. Ejecuta flutter build web.');
  }
  res.sendFile(indexMovil);
});

app.get('*', (req, res, next) => {
  if (req.path.startsWith('/api/')) return next();
  res.sendFile(path.join(__dirname, '..', 'public', 'index.html'));
});

app.use((err, _req, res, _next) => {
  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    return res.status(400).json({ error: 'JSON no válido' });
  }
  console.error(err);
  res.status(500).json({ error: 'Error interno del servidor' });
});

initSchema()
  .then(() => {
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`API escuchando en puerto ${PORT}`);
    });
  })
  .catch((err) => {
    console.error('No se pudo iniciar:', err);
    process.exit(1);
  });
