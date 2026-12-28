const { hashPassword } = require('./utils');

async function seedUsuarios(queryable) {
  const count = await queryable.query('SELECT COUNT(*)::int AS n FROM usuarios');
  if (count.rows[0].n > 0) return;

  const adminPassword = process.env.SEED_ADMIN_PASSWORD;
  const mensajeroPassword = process.env.SEED_MENSAJERO_PASSWORD;
  if (!adminPassword || !mensajeroPassword) {
    console.log('No hay usuarios iniciales: faltan las variables de alta.');
    return;
  }

  await queryable.query(
    `INSERT INTO usuarios (numero_mensajero, nombre, password_hash, rol) VALUES
     ($1, $2, $3, 'mensajero'),
     ($4, $5, $6, 'administrador')`,
    [
      'MSG001',
      'Juan Mensajero',
      hashPassword(mensajeroPassword),
      'ADM001',
      'Ana Administradora',
      hashPassword(adminPassword),
    ],
  );
  console.log('Usuarios iniciales creados.');
}

module.exports = { seedUsuarios };
