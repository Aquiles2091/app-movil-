require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { pool } = require('./db');
const crypto = require('crypto');

function hashPassword(password) {
  return crypto.createHash('sha256').update(password).digest('hex');
}

async function seedUsuarios(client) {
  const count = await client.query('SELECT COUNT(*)::int AS n FROM usuarios');
  if (count.rows[0].n > 0) return;

  await client.query(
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
  console.log('Usuarios demo insertados (MSG001/1234, ADM001/admin)');
}

async function migrate() {
  const sqlPath = path.join(__dirname, '..', 'sql', 'schema.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  const client = await pool.connect();
  try {
    await client.query(sql);
    await seedUsuarios(client);
    console.log('Migración completada.');
  } finally {
    client.release();
    await pool.end();
  }
}

migrate().catch((err) => {
  console.error(err);
  process.exit(1);
});
