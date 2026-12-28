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
