const { Pool } = require('pg');

function opcionesSsl(connectionString) {
  if (!connectionString || connectionString.includes('localhost') || connectionString.includes('127.0.0.1')) {
    return false;
  }
  const sinEsquema = String(connectionString).replace(/^[a-z]+:\/\//i, '');
  const sinAuth = sinEsquema.includes('@') ? sinEsquema.slice(sinEsquema.lastIndexOf('@') + 1) : sinEsquema;
  const host = sinAuth.split(/[/:?]/)[0];
  // La URL interna de Render no tiene puntos y usa un certificado autofirmado.
  if (!host.includes('.')) return { rejectUnauthorized: false };
  return { rejectUnauthorized: true };
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: opcionesSsl(process.env.DATABASE_URL),
});

pool.on('error', (err) => {
  console.error('Error inesperado en el pool PostgreSQL', err);
});

module.exports = { pool };
