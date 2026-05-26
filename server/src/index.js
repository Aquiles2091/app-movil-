require('dotenv').config();
const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');
const { pool } = require('./db');
const {
  hashPassword,
  verifyPassword,
  formatNumeroAlbaran,
  mapAlbaranRow,
  mapUsuarioRow,
  requireApiKey,
} = require('./utils');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json({ limit: '10mb' }));

async function initSchema() {
  const sqlPath = path.join(__dirname, '..', 'sql', 'schema.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  await pool.query(sql);

  const count = await pool.query('SELECT COUNT(*)::int AS n FROM usuarios');
  if (count.rows[0].n === 0) {
    await pool.query(
      `INSERT INTO usuarios (numero_mensajero, nombre, password_hash, rol) VALUES
       ($1, $2, $3, 'mensajero'),
       ($4, $5, $6, 'administrador')`,
      [
        'MSG001',
        'Juan Mensajero',
        hashPassword('1234'),
        'ADM001',
        'Ana Administradora',
        hashPassword('admin'),
      ],
    );
  }
}

app.get('/api/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, service: 'albaran-paquetes-api' });
  } catch (e) {
    res.status(503).json({ ok: false, error: e.message });
  }
});

// --- Auth / usuarios ---
app.post('/api/auth/login', async (req, res) => {
  const { numero_mensajero, password } = req.body;
  if (!numero_mensajero || !password) {
    return res.status(400).json({ error: 'Credenciales requeridas' });
  }
  const result = await pool.query(
    'SELECT * FROM usuarios WHERE numero_mensajero = $1',
    [String(numero_mensajero).trim()],
  );
  if (result.rows.length === 0) {
    return res.status(401).json({ error: 'Usuario o contraseña incorrectos' });
  }
  const row = result.rows[0];
  if (!verifyPassword(password, row.password_hash)) {
    return res.status(401).json({ error: 'Usuario o contraseña incorrectos' });
  }
  res.json(mapUsuarioRow(row));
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

// --- Albaranes ---
app.get('/api/albaranes/siguiente-numero', async (_req, res) => {
  const seq = await pool.query(
    'SELECT ultimo_numero, prefijo FROM secuencia_albaran WHERE id = 1',
  );
  const { ultimo_numero, prefijo } = seq.rows[0];
  res.json({
    numero: formatNumeroAlbaran(prefijo, ultimo_numero + 1),
  });
});

app.get('/api/albaranes', async (req, res) => {
  const limite = Math.min(parseInt(req.query.limite || '200', 10), 500);
  const result = await pool.query(
    `SELECT * FROM albaranes ORDER BY fecha_creacion DESC LIMIT $1`,
    [limite],
  );
  res.json(result.rows.map(mapAlbaranRow));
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

app.post('/api/albaranes', async (req, res) => {
  const b = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const seq = await client.query(
      'SELECT ultimo_numero, prefijo FROM secuencia_albaran WHERE id = 1 FOR UPDATE',
    );
    const siguiente = seq.rows[0].ultimo_numero + 1;
    const prefijo = seq.rows[0].prefijo;
    const numeroAlbaran = formatNumeroAlbaran(prefijo, siguiente);

    await client.query(
      'UPDATE secuencia_albaran SET ultimo_numero = $1 WHERE id = 1',
      [siguiente],
    );

    const insert = await client.query(
      `INSERT INTO albaranes (
        numero_albaran, numero_cliente, numero_referencia, numero_bultos,
        tipo_operacion, tipo_servicio, tipo_paquete, fecha_creacion,
        facturado, codigo_escaneado, nombre_destinatario, id_destinatario,
        firma_destinatario, usuario_id, usuario_numero, usuario_nombre, usuario_rol
      ) VALUES (
        $1,$2,$3,$4,$5,$6,$7, COALESCE($8::timestamptz, NOW()),
        FALSE, $9, $10, $11, $12, $13, $14, $15, $16
      ) RETURNING *`,
      [
        numeroAlbaran,
        b.numero_cliente,
        b.numero_referencia,
        b.numero_bultos,
        b.tipo_operacion,
        b.tipo_servicio,
        b.tipo_paquete,
        b.fecha_creacion || null,
        b.codigo_escaneado || null,
        b.nombre_destinatario || null,
        b.id_destinatario || null,
        b.firma_destinatario || null,
        b.usuario_id || null,
        b.usuario_numero || null,
        b.usuario_nombre || null,
        b.usuario_rol || null,
      ],
    );
    await client.query('COMMIT');
    res.status(201).json(mapAlbaranRow(insert.rows[0]));
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
});

/** App de facturación: marcar albaranes como facturados por cliente */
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

app.use((err, _req, res, _next) => {
  console.error(err);
  res.status(500).json({ error: 'Error interno del servidor' });
});

initSchema()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`API escuchando en puerto ${PORT}`);
    });
  })
  .catch((err) => {
    console.error('No se pudo iniciar:', err);
    process.exit(1);
  });
