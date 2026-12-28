const fs = require('fs');
const path = require('path');
const bwipjs = require('bwip-js');

const URL_WEB = 'https://www.pulidoexpres.es/';
const TEXTO_QR =
  'Escanea y visita nuestra página web y conoce nuestros servicios. 🌐 ¡Te esperamos en Pulidos Express!';

const SERVICIOS = {
  express12: 'Express 12 horas',
  normal24: 'Normal 24 horas',
  estandar: 'Estándar',
};

function escaparHtml(valor) {
  return String(valor ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function textoOGuion(valor) {
  const limpio = String(valor ?? '').trim();
  return limpio ? escaparHtml(limpio) : '—';
}

function fechaCorta(valor) {
  const fecha = valor ? new Date(valor) : new Date();
  if (Number.isNaN(fecha.getTime())) return '—';
  const dia = String(fecha.getDate()).padStart(2, '0');
  const mes = String(fecha.getMonth() + 1).padStart(2, '0');
  return `${dia}/${mes}/${fecha.getFullYear()}`;
}

function logoDataUri() {
  const ruta = path.join(__dirname, '..', 'public', 'logo_pulido_express_etiqueta.png');
  const png = fs.readFileSync(ruta);
  return `data:image/png;base64,${png.toString('base64')}`;
}

async function imagenCodigo(opciones) {
  const png = await bwipjs.toBuffer(opciones);
  return `data:image/png;base64,${png.toString('base64')}`;
}

function bloqueParte(titulo, datos) {
  return `
    <section class="parte">
      <div class="lado">${titulo}</div>
      <div class="datos">
        <strong>${textoOGuion(datos.nombre)}</strong>
        <div>${textoOGuion(datos.direccion)}</div>
        <div>${textoOGuion(datos.codigoPostal)} · ${textoOGuion(datos.localidad)} · ${textoOGuion(datos.ciudad)}</div>
        <div>${datos.telefono ? escaparHtml(datos.telefono) : ''}</div>
      </div>
    </section>`;
}

async function htmlEtiqueta(row) {
  const bultos = Math.max(1, parseInt(row.numero_bultos, 10) || 1);
  const numero = escaparHtml(row.numero_albaran);
  const servicio = escaparHtml(SERVICIOS[row.tipo_servicio] || row.tipo_servicio || '—');
  const peso = textoOGuion(row.peso);
  const fecha = escaparHtml(fechaCorta(row.fecha_creacion));
  const cp = textoOGuion(row.destinatario_codigo_postal);
  const localidad = textoOGuion(row.destinatario_localidad);
  const ciudad = textoOGuion(row.destinatario_ciudad);
  const logo = logoDataUri();
  const qr = await imagenCodigo({
    bcid: 'qrcode',
    text: URL_WEB,
    scale: 3,
    padding: 1,
  });
  const barcode = await imagenCodigo({
    bcid: 'code128',
    text: row.numero_albaran,
    scale: 3,
    height: 14,
    includetext: true,
    textxalign: 'center',
  });

  const paginas = [];
  for (let indice = 1; indice <= bultos; indice += 1) {
    paginas.push(`
      <article class="etiqueta">
        <header class="cabecera">
          <img class="logo" src="${logo}" alt="Pulido Express">
          <div class="qr-bloque">
            <img class="qr" src="${qr}" alt="QR de Pulido Express">
            <p>${escaparHtml(TEXTO_QR)}</p>
          </div>
        </header>
        ${bloqueParte('Remitente', {
          nombre: row.remitente_nombre,
          direccion: row.remitente_direccion,
          codigoPostal: row.remitente_codigo_postal,
          localidad: row.remitente_localidad,
          ciudad: row.remitente_ciudad,
          telefono: row.remitente_telefono,
        })}
        ${bloqueParte('Destinatario', {
          nombre: row.destinatario_nombre || row.nombre_destinatario,
          direccion: row.destinatario_direccion,
          codigoPostal: row.destinatario_codigo_postal,
          localidad: row.destinatario_localidad,
          ciudad: row.destinatario_ciudad,
          telefono: row.destinatario_telefono,
        })}
        <section class="servicio">
          <div>
            <strong>${servicio}</strong>
            <div>${fecha} · Peso: ${peso}</div>
            <div>${numero}</div>
          </div>
          <div class="bultos">${indice}/${bultos}</div>
        </section>
        <section class="zona">
          <div class="localidad">${localidad}</div>
          <div class="ciudad">${ciudad}</div>
          <div class="cp">${cp}</div>
        </section>
        <img class="barcode" src="${barcode}" alt="${numero}">
      </article>`);
  }

  return `<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>Etiqueta ${numero}</title>
  <style>
    @page { size: 100mm 150mm; margin: 3mm; }
    * { box-sizing: border-box; }
    body { margin: 0; color: #111; font-family: Arial, Helvetica, sans-serif; background: #fff; }
    .etiqueta {
      width: 94mm;
      height: 144mm;
      display: flex;
      flex-direction: column;
      page-break-after: always;
      overflow: hidden;
    }
    .cabecera {
      display: grid;
      grid-template-columns: 1fr 34mm;
      gap: 2mm;
      align-items: start;
      padding-bottom: 2mm;
      border-bottom: 0.4mm solid #111;
    }
    .logo { width: 52mm; height: auto; display: block; }
    .qr-bloque { text-align: center; }
    .qr { width: 22mm; height: 22mm; display: block; margin: 0 auto 1mm; }
    .qr-bloque p { margin: 0; font-size: 7.5px; line-height: 1.2; }
    .parte {
      display: grid;
      grid-template-columns: 7mm 1fr;
      gap: 2mm;
      padding: 2mm 0;
      border-bottom: 0.4mm solid #111;
      min-height: 22mm;
    }
    .lado {
      writing-mode: vertical-rl;
      transform: rotate(180deg);
      font-size: 9px;
      font-weight: 700;
      letter-spacing: 0.04em;
      text-align: center;
    }
    .datos { font-size: 11px; line-height: 1.3; }
    .datos strong { font-size: 13px; }
    .servicio {
      display: flex;
      justify-content: space-between;
      align-items: flex-end;
      gap: 3mm;
      padding: 2mm 0;
      border-bottom: 0.4mm solid #111;
      font-size: 11px;
    }
    .servicio strong { font-size: 16px; }
    .bultos { font-size: 22px; font-weight: 700; }
    .zona {
      flex: 1;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 2mm 0;
      text-align: center;
    }
    .localidad { font-size: 18px; font-weight: 800; text-transform: uppercase; }
    .ciudad { font-size: 13px; font-weight: 700; margin-top: 1mm; }
    .cp { font-size: 34px; font-weight: 800; letter-spacing: 0.08em; margin-top: 1mm; }
    .barcode { width: 100%; height: 18mm; object-fit: contain; }
    @media screen {
      body { background: #f6f3fb; padding: 16px; }
      .etiqueta { margin: 0 auto 16px; background: #fff; box-shadow: 0 8px 24px rgba(0,0,0,0.08); }
    }
    @media print { body { background: #fff; } }
  </style>
</head>
<body>
  ${paginas.join('\n')}
  <script>window.addEventListener('load', () => window.print());</script>
</body>
</html>`;
}

module.exports = { htmlEtiqueta, URL_WEB, TEXTO_QR };
