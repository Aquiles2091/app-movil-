const { formatNumeroAlbaran } = require('./utils');
const { completarUbicaciones } = require('./codigo_postal');

const ESTADOS = new Set(['pendiente', 'en_reparto', 'entregado', 'incidencia']);
const TIPOS_EVIDENCIA = new Set(['portal', 'direccion', 'firma', 'documento', 'otra']);

function texto(valor, max = 300) {
  if (valor == null) return null;
  const limpio = String(valor).trim();
  if (!limpio) return null;
  return limpio.slice(0, max);
}

function enteroPositivo(valor, defecto = 1) {
  const n = parseInt(valor, 10);
  if (!Number.isFinite(n) || n < 1) return defecto;
  return n;
}

function normalizarAlta(body = {}) {
  const destinatarioNombre = texto(body.destinatario_nombre || body.nombre_destinatario, 200);
  const remitenteNombre = texto(body.remitente_nombre, 200);
  const numeroCliente = texto(body.numero_cliente, 100)
    || texto(body.destinatario_telefono, 100)
    || destinatarioNombre
    || 'OFICINA';
  const numeroReferencia = texto(body.numero_referencia, 100) || 'SIN-REF';

  return {
    numero_cliente: numeroCliente,
    numero_referencia: numeroReferencia,
    numero_bultos: enteroPositivo(body.numero_bultos, 1),
    tipo_operacion: texto(body.tipo_operacion, 20) || 'entrega',
    tipo_servicio: texto(body.tipo_servicio, 20) || 'normal24',
    tipo_paquete: texto(body.tipo_paquete, 20) || 'local',
    fecha_creacion: body.fecha_creacion || null,
    codigo_escaneado: texto(body.codigo_escaneado, 500),
    nombre_destinatario: destinatarioNombre,
    id_destinatario: texto(body.id_destinatario, 100),
    firma_destinatario: body.firma_destinatario || null,
    usuario_id: body.usuario_id || null,
    usuario_numero: texto(body.usuario_numero, 50),
    usuario_nombre: texto(body.usuario_nombre, 200),
    usuario_rol: texto(body.usuario_rol, 20),
    remitente_nombre: remitenteNombre,
    remitente_direccion: texto(body.remitente_direccion, 300),
    remitente_codigo_postal: texto(body.remitente_codigo_postal, 20),
    remitente_localidad: texto(body.remitente_localidad, 120),
    remitente_ciudad: texto(body.remitente_ciudad, 120),
    remitente_telefono: texto(body.remitente_telefono, 40),
    remitente_correo: texto(body.remitente_correo, 150),
    destinatario_nombre: destinatarioNombre,
    destinatario_direccion: texto(body.destinatario_direccion, 300),
    destinatario_codigo_postal: texto(body.destinatario_codigo_postal, 20),
    destinatario_localidad: texto(body.destinatario_localidad, 120),
    destinatario_ciudad: texto(body.destinatario_ciudad, 120),
    destinatario_telefono: texto(body.destinatario_telefono, 40),
    destinatario_correo: texto(body.destinatario_correo, 150),
    incidencia: texto(body.incidencia, 2000),
    numero_visitas: Math.max(0, parseInt(body.numero_visitas, 10) || 0),
    peso: texto(body.peso, 40),
    estado: ESTADOS.has(body.estado) ? body.estado : 'pendiente',
    foto_documento: body.foto_documento || null,
    origen: texto(body.origen, 20) || 'oficina',
  };
}

function validarAltaOficina(datos) {
  const faltan = [];
  if (!datos.remitente_nombre) faltan.push('nombre del remitente');
  if (!datos.remitente_direccion) faltan.push('dirección del remitente');
  if (!datos.remitente_codigo_postal) faltan.push('código postal del remitente');
  if (!datos.destinatario_nombre) faltan.push('nombre del destinatario');
  if (!datos.destinatario_direccion) faltan.push('dirección del destinatario');
  if (!datos.destinatario_codigo_postal) faltan.push('código postal del destinatario');
  return faltan;
}

async function crearAlbaran(client, body) {
  const datos = normalizarAlta(body);
  await completarUbicaciones(datos);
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

  if (!datos.numero_referencia || datos.numero_referencia === 'SIN-REF') {
    datos.numero_referencia = numeroAlbaran;
  }

  const insert = await client.query(
    `INSERT INTO albaranes (
      numero_albaran, numero_cliente, numero_referencia, numero_bultos,
      tipo_operacion, tipo_servicio, tipo_paquete, fecha_creacion,
      facturado, codigo_escaneado, nombre_destinatario, id_destinatario,
      firma_destinatario, usuario_id, usuario_numero, usuario_nombre, usuario_rol,
      remitente_nombre, remitente_direccion, remitente_codigo_postal,
      remitente_localidad, remitente_ciudad, remitente_telefono, remitente_correo,
      destinatario_nombre, destinatario_direccion, destinatario_codigo_postal,
      destinatario_localidad, destinatario_ciudad, destinatario_telefono,
      destinatario_correo, incidencia, numero_visitas, estado, foto_documento, origen, peso
    ) VALUES (
      $1,$2,$3,$4,$5,$6,$7, COALESCE($8::timestamptz, NOW()),
      FALSE, $9, $10, $11, $12, $13, $14, $15, $16,
      $17,$18,$19,$20,$21,$22,$23,$24,$25,$26,$27,$28,$29,$30,$31,$32,$33,$34,$35,$36
    ) RETURNING *`,
    [
      numeroAlbaran,
      datos.numero_cliente,
      datos.numero_referencia,
      datos.numero_bultos,
      datos.tipo_operacion,
      datos.tipo_servicio,
      datos.tipo_paquete,
      datos.fecha_creacion,
      datos.codigo_escaneado,
      datos.nombre_destinatario,
      datos.id_destinatario,
      datos.firma_destinatario,
      datos.usuario_id,
      datos.usuario_numero,
      datos.usuario_nombre,
      datos.usuario_rol,
      datos.remitente_nombre,
      datos.remitente_direccion,
      datos.remitente_codigo_postal,
      datos.remitente_localidad,
      datos.remitente_ciudad,
      datos.remitente_telefono,
      datos.remitente_correo,
      datos.destinatario_nombre,
      datos.destinatario_direccion,
      datos.destinatario_codigo_postal,
      datos.destinatario_localidad,
      datos.destinatario_ciudad,
      datos.destinatario_telefono,
      datos.destinatario_correo,
      datos.incidencia,
      datos.numero_visitas,
      datos.estado,
      datos.foto_documento,
      datos.origen,
      datos.peso,
    ],
  );

  return insert.rows[0];
}

function claveColumna(nombre) {
  return String(nombre || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_|_$/g, '');
}

const ALIAS_COLUMNAS = {
  remitente_nombre: ['remitente_nombre', 'remitente', 'nombre_remitente', 'origen_nombre'],
  remitente_direccion: ['remitente_direccion', 'direccion_remitente', 'origen_direccion'],
  remitente_codigo_postal: ['remitente_codigo_postal', 'remitente_cp', 'cp_remitente', 'codigo_postal_remitente'],
  remitente_localidad: ['remitente_localidad', 'localidad_remitente'],
  remitente_ciudad: ['remitente_ciudad', 'ciudad_remitente'],
  remitente_telefono: ['remitente_telefono', 'telefono_remitente', 'tel_remitente'],
  remitente_correo: ['remitente_correo', 'remitente_email', 'email_remitente', 'correo_remitente'],
  destinatario_nombre: ['destinatario_nombre', 'destinatario', 'nombre_destinatario'],
  destinatario_direccion: ['destinatario_direccion', 'direccion_destinatario', 'direccion'],
  destinatario_codigo_postal: ['destinatario_codigo_postal', 'destinatario_cp', 'cp_destinatario', 'codigo_postal_destinatario', 'codigo_postal', 'cp'],
  destinatario_localidad: ['destinatario_localidad', 'localidad_destinatario', 'localidad'],
  destinatario_ciudad: ['destinatario_ciudad', 'ciudad_destinatario', 'ciudad'],
  destinatario_telefono: ['destinatario_telefono', 'telefono_destinatario', 'telefono', 'tel_destinatario'],
  destinatario_correo: ['destinatario_correo', 'destinatario_email', 'email_destinatario', 'correo_destinatario', 'correo', 'email'],
  numero_bultos: ['numero_bultos', 'bultos'],
  numero_referencia: ['numero_referencia', 'referencia', 'ref'],
  numero_cliente: ['numero_cliente', 'cliente'],
  tipo_servicio: ['tipo_servicio', 'servicio'],
  tipo_paquete: ['tipo_paquete', 'paquete'],
  incidencia: ['incidencia', 'incidencias'],
  numero_visitas: ['numero_visitas', 'visitas'],
  peso: ['peso', 'peso_kg', 'weight'],
};

function mapearFilaExcel(fila) {
  const normalizada = {};
  for (const [clave, valor] of Object.entries(fila || {})) {
    normalizada[claveColumna(clave)] = valor;
  }

  const salida = {};
  for (const [campo, alias] of Object.entries(ALIAS_COLUMNAS)) {
    for (const nombre of alias) {
      if (normalizada[nombre] != null && String(normalizada[nombre]).trim() !== '') {
        salida[campo] = normalizada[nombre];
        break;
      }
    }
  }
  return salida;
}

module.exports = {
  ESTADOS,
  TIPOS_EVIDENCIA,
  texto,
  normalizarAlta,
  validarAltaOficina,
  crearAlbaran,
  mapearFilaExcel,
};
