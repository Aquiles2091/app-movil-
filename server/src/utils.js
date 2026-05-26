const crypto = require('crypto');

function hashPassword(password) {
  return crypto.createHash('sha256').update(password).digest('hex');
}

function verifyPassword(password, hash) {
  return hashPassword(password) === hash;
}

function formatNumeroAlbaran(prefijo, numero) {
  return `${prefijo}-${String(numero).padStart(8, '0')}`;
}

function mapAlbaranRow(row) {
  return {
    id: row.id,
    numero_albaran: row.numero_albaran,
    numero_cliente: row.numero_cliente,
    numero_referencia: row.numero_referencia,
    numero_bultos: row.numero_bultos,
    tipo_operacion: row.tipo_operacion,
    tipo_servicio: row.tipo_servicio,
    tipo_paquete: row.tipo_paquete,
    fecha_creacion: row.fecha_creacion,
    facturado: row.facturado,
    codigo_escaneado: row.codigo_escaneado,
    nombre_destinatario: row.nombre_destinatario,
    id_destinatario: row.id_destinatario,
    firma_destinatario: row.firma_destinatario,
    usuario_id: row.usuario_id,
    usuario_numero: row.usuario_numero,
    usuario_nombre: row.usuario_nombre,
    usuario_rol: row.usuario_rol,
  };
}

function mapUsuarioRow(row) {
  return {
    id: row.id,
    numero_mensajero: row.numero_mensajero,
    nombre: row.nombre,
    rol: row.rol,
  };
}

function requireApiKey(req, res, next) {
  const key = process.env.API_KEY;
  if (!key) return next();
  const header = req.headers['x-api-key'];
  if (header !== key) {
    return res.status(401).json({ error: 'API key inválida' });
  }
  next();
}

module.exports = {
  hashPassword,
  verifyPassword,
  formatNumeroAlbaran,
  mapAlbaranRow,
  mapUsuarioRow,
  requireApiKey,
};
