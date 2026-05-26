-- Esquema PostgreSQL compartido: app móvil + app de facturación

CREATE TABLE IF NOT EXISTS usuarios (
  id SERIAL PRIMARY KEY,
  numero_mensajero VARCHAR(50) NOT NULL UNIQUE,
  nombre VARCHAR(200) NOT NULL,
  password_hash VARCHAR(128) NOT NULL,
  rol VARCHAR(20) NOT NULL CHECK (rol IN ('administrador', 'mensajero')),
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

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

CREATE INDEX IF NOT EXISTS idx_albaranes_cliente ON albaranes(numero_cliente);
CREATE INDEX IF NOT EXISTS idx_albaranes_facturado ON albaranes(facturado);
CREATE INDEX IF NOT EXISTS idx_albaranes_fecha ON albaranes(fecha_creacion DESC);
