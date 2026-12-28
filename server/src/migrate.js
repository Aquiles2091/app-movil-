require('dotenv').config();
const fs = require('fs');
const path = require('path');
const { pool } = require('./db');
const { seedUsuarios } = require('./seed');

async function migrate() {
  if (!process.env.DATABASE_URL) {
    console.log('migrate: DATABASE_URL no definida, se omite');
    return;
  }
  const sqlPath = path.join(__dirname, '..', 'sql', 'schema.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  const extraPath = path.join(__dirname, '..', 'migrations', '002_password_hash.sql');
  const extra = fs.readFileSync(extraPath, 'utf8');
  const repartidorPath = path.join(__dirname, '..', 'migrations', '003_repartidor.sql');
  const repartidor = fs.readFileSync(repartidorPath, 'utf8');
  const fechasPath = path.join(__dirname, '..', 'migrations', '004_fechas_seguimiento.sql');
  const fechas = fs.readFileSync(fechasPath, 'utf8');
  const pesoPath = path.join(__dirname, '..', 'migrations', '005_peso.sql');
  const peso = fs.readFileSync(pesoPath, 'utf8');
  const ubicacionPath = path.join(__dirname, '..', 'migrations', '006_localidad_ciudad.sql');
  const ubicacion = fs.readFileSync(ubicacionPath, 'utf8');
  const posicionesPath = path.join(__dirname, '..', 'migrations', '007_posiciones.sql');
  const posiciones = fs.readFileSync(posicionesPath, 'utf8');
  const client = await pool.connect();
  try {
    await client.query(sql);
    await client.query(extra);
    await client.query(repartidor);
    await client.query(fechas);
    await client.query(peso);
    await client.query(ubicacion);
    await client.query(posiciones);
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
