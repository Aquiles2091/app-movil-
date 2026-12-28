ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_id INTEGER REFERENCES usuarios(id);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_numero VARCHAR(50);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS repartidor_nombre VARCHAR(200);
CREATE INDEX IF NOT EXISTS idx_albaranes_repartidor ON albaranes(repartidor_id);
