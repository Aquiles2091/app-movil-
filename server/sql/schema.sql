-- Esquema PostgreSQL compartido: app de oficina + app móvil + facturación

CREATE TABLE IF NOT EXISTS usuarios (
  id SERIAL PRIMARY KEY,
  numero_mensajero VARCHAR(50) NOT NULL UNIQUE,
  nombre VARCHAR(200) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  rol VARCHAR(20) NOT NULL CHECK (rol IN ('administrador', 'mensajero')),
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE usuarios ALTER COLUMN password_hash TYPE VARCHAR(255);

CREATE TABLE IF NOT EXISTS secuencia_albaran (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  ultimo_numero INTEGER NOT NULL DEFAULT 0,
  prefijo VARCHAR(10) NOT NULL DEFAULT 'ALB'
);

INSERT INTO secuencia_albaran (id, ultimo_numero, prefijo)
VALUES (1, 0, 'ALB')
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS albaranes (
  id SERIAL PRIMARY KEY,
  numero_albaran VARCHAR(30) NOT NULL UNIQUE,
  numero_cliente VARCHAR(100) NOT NULL,
  numero_referencia VARCHAR(100) NOT NULL,
  numero_bultos INTEGER NOT NULL,
  tipo_operacion VARCHAR(20) NOT NULL,
  tipo_servicio VARCHAR(20) NOT NULL,
  tipo_paquete VARCHAR(20) NOT NULL,
  fecha_creacion TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  facturado BOOLEAN NOT NULL DEFAULT FALSE,
  codigo_escaneado TEXT,
  nombre_destinatario VARCHAR(200),
  id_destinatario VARCHAR(100),
  firma_destinatario TEXT,
  usuario_id INTEGER REFERENCES usuarios(id),
  usuario_numero VARCHAR(50),
  usuario_nombre VARCHAR(200),
  usuario_rol VARCHAR(20)
);

ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_nombre VARCHAR(200);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_direccion VARCHAR(300);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_codigo_postal VARCHAR(20);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_telefono VARCHAR(40);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_correo VARCHAR(150);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_nombre VARCHAR(200);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_direccion VARCHAR(300);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_codigo_postal VARCHAR(20);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_telefono VARCHAR(40);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_correo VARCHAR(150);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS incidencia TEXT;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS numero_visitas INTEGER NOT NULL DEFAULT 0;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS estado VARCHAR(30) NOT NULL DEFAULT 'pendiente';
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS foto_documento TEXT;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS origen VARCHAR(20) NOT NULL DEFAULT 'movil';
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_id INTEGER REFERENCES usuarios(id);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_numero VARCHAR(50);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_nombre VARCHAR(200);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS fecha_asignacion TIMESTAMPTZ;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS fecha_incidencia TIMESTAMPTZ;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS fecha_entrega TIMESTAMPTZ;
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS peso VARCHAR(40);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_localidad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_ciudad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_localidad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_ciudad VARCHAR(120);

CREATE INDEX IF NOT EXISTS idx_albaranes_cliente ON albaranes(numero_cliente);
CREATE INDEX IF NOT EXISTS idx_albaranes_facturado ON albaranes(facturado);
CREATE INDEX IF NOT EXISTS idx_albaranes_fecha ON albaranes(fecha_creacion DESC);
CREATE INDEX IF NOT EXISTS idx_albaranes_estado ON albaranes(estado);
CREATE INDEX IF NOT EXISTS idx_albaranes_repartidor ON albaranes(repartidor_id);

CREATE TABLE IF NOT EXISTS albaran_evidencias (
  id SERIAL PRIMARY KEY,
  albaran_id INTEGER NOT NULL REFERENCES albaranes(id) ON DELETE CASCADE,
  tipo VARCHAR(30) NOT NULL CHECK (tipo IN ('portal', 'direccion', 'firma', 'documento', 'otra')),
  imagen TEXT NOT NULL,
  nota VARCHAR(300),
  usuario_id INTEGER REFERENCES usuarios(id),
  usuario_numero VARCHAR(50),
  usuario_nombre VARCHAR(200),
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_evidencias_albaran ON albaran_evidencias(albaran_id, creado_en DESC);

CREATE TABLE IF NOT EXISTS sesiones (
  token VARCHAR(64) PRIMARY KEY,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  expira_en TIMESTAMPTZ NOT NULL,
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sesiones_usuario ON sesiones(usuario_id);

CREATE TABLE IF NOT EXISTS posiciones_mensajero (
  id SERIAL PRIMARY KEY,
  usuario_id INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
  latitud DOUBLE PRECISION NOT NULL,
  longitud DOUBLE PRECISION NOT NULL,
  precision_metros DOUBLE PRECISION,
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_posiciones_usuario_fecha
  ON posiciones_mensajero (usuario_id, creado_en DESC);
