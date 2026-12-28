const crypto = require('crypto');

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(String(password), salt, 64).toString('hex');
  return `scrypt$${salt}$${hash}`;
}

function verifyPassword(password, stored) {
  const valor = String(stored || '');
  if (valor.startsWith('scrypt$')) {
    const [, salt, hash] = valor.split('$');
    if (!salt || !hash) return false;
    const calculado = crypto.scryptSync(String(password), salt, 64);
    const esperado = Buffer.from(hash, 'hex');
    return esperado.length === calculado.length && crypto.timingSafeEqual(esperado, calculado);
  }
  const legado = crypto.createHash('sha256').update(String(password)).digest('hex');
  const a = Buffer.from(legado);
  const b = Buffer.from(valor);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

function esImagenSegura(valor) {
  if (typeof valor !== 'string' || !valor) return false;
  const limpio = valor.includes(',') ? valor.split(',').pop() : valor;
  if (!/^[A-Za-z0-9+/]+={0,2}$/.test(limpio) || limpio.length > 8_000_000) {
    return false;
  }
  let bytes;
  try {
    bytes = Buffer.from(limpio, 'base64');
  } catch (_) {
    return false;
  }
  if (bytes.length < 24) return false;
  const jpeg = bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  const png = bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47;
  const webp = bytes.slice(0, 4).toString() === 'RIFF' && bytes.slice(8, 12).toString() === 'WEBP';
  return jpeg || png || webp;
}

function formatNumeroAlbaran(prefijo, numero) {
  return `${prefijo}-${String(numero).padStart(8, '0')}`;
}

function mapAlbaranRow(row, { incluirImagenes = true } = {}) {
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
    nombre_destinatario: row.nombre_destinatario || row.destinatario_nombre,
    id_destinatario: row.id_destinatario,
    firma_destinatario: incluirImagenes ? row.firma_destinatario : null,
    usuario_id: row.usuario_id,
    usuario_numero: row.usuario_numero,
    usuario_nombre: row.usuario_nombre,
    usuario_rol: row.usuario_rol,
    remitente_nombre: row.remitente_nombre,
    remitente_direccion: row.remitente_direccion,
    remitente_codigo_postal: row.remitente_codigo_postal,
    remitente_localidad: row.remitente_localidad,
    remitente_ciudad: row.remitente_ciudad,
    remitente_telefono: row.remitente_telefono,
    remitente_correo: row.remitente_correo,
    destinatario_nombre: row.destinatario_nombre || row.nombre_destinatario,
    destinatario_direccion: row.destinatario_direccion,
    destinatario_codigo_postal: row.destinatario_codigo_postal,
    destinatario_localidad: row.destinatario_localidad,
    destinatario_ciudad: row.destinatario_ciudad,
    destinatario_telefono: row.destinatario_telefono,
    destinatario_correo: row.destinatario_correo,
    incidencia: row.incidencia,
    numero_visitas: row.numero_visitas == null ? 0 : Number(row.numero_visitas),
    estado: row.estado || 'pendiente',
    foto_documento: incluirImagenes ? row.foto_documento : null,
    origen: row.origen || 'movil',
    repartidor_id: row.repartidor_id,
    repartidor_numero: row.repartidor_numero,
    repartidor_nombre: row.repartidor_nombre,
    fecha_asignacion: row.fecha_asignacion,
    fecha_incidencia: row.fecha_incidencia,
    fecha_entrega: row.fecha_entrega,
    peso: row.peso,
    tiene_firma: Boolean(row.firma_destinatario),
    tiene_documento: Boolean(row.foto_documento),
  };
}

function mapEvidenciaRow(row, { incluirImagen = true } = {}) {
  return {
    id: row.id,
    albaran_id: row.albaran_id,
    tipo: row.tipo,
    imagen: incluirImagen ? row.imagen : null,
    nota: row.nota,
    usuario_id: row.usuario_id,
    usuario_numero: row.usuario_numero,
    usuario_nombre: row.usuario_nombre,
    creado_en: row.creado_en,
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
  if (!key) {
    return res.status(503).json({ error: 'La clave de facturación no está configurada' });
  }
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
  mapEvidenciaRow,
  mapUsuarioRow,
  requireApiKey,
  esImagenSegura,
};
