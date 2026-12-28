ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_localidad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS remitente_ciudad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_localidad VARCHAR(120);
ALTER TABLE albaranes ADD COLUMN IF NOT EXISTS destinatario_ciudad VARCHAR(120);
