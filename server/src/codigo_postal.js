const cache = new Map();

function limpio(valor) {
  const texto = String(valor ?? '').trim();
  return texto || null;
}

function normalizarCp(valor) {
  return String(valor ?? '').replace(/\s+/g, '').trim();
}

function desdeNominatim(address = {}) {
  const localidad = limpio(
    address.city_district
      || address.suburb
      || address.village
      || address.town
      || address.municipality
      || address.city,
  );
  const ciudad = limpio(
    address.city
      || address.town
      || address.municipality
      || address.province
      || address.state,
  );
  return { localidad, ciudad };
}

async function consultarNominatim(cp) {
  const url = new URL('https://nominatim.openstreetmap.org/search');
  url.searchParams.set('postalcode', cp);
  url.searchParams.set('country', 'Spain');
  url.searchParams.set('format', 'json');
  url.searchParams.set('addressdetails', '1');
  url.searchParams.set('limit', '1');
  const respuesta = await fetch(url, {
    headers: {
      Accept: 'application/json',
      'User-Agent': 'PulidoExpressAlbaranes/1.0 (oficina de albaranes)',
    },
  });
  if (!respuesta.ok) return null;
  const datos = await respuesta.json();
  if (!Array.isArray(datos) || !datos[0] || !datos[0].address) return null;
  return desdeNominatim(datos[0].address);
}

async function consultarZippopotam(cp) {
  const respuesta = await fetch(`https://api.zippopotam.us/es/${encodeURIComponent(cp)}`);
  if (!respuesta.ok) return null;
  const datos = await respuesta.json();
  const lugar = Array.isArray(datos.places) ? datos.places[0] : null;
  if (!lugar) return null;
  return {
    localidad: limpio(lugar['place name']),
    ciudad: limpio(lugar.state || lugar['place name']),
  };
}

async function buscarCodigoPostal(codigoPostal) {
  const cp = normalizarCp(codigoPostal);
  if (!/^\d{5}$/.test(cp)) {
    return { codigo_postal: cp, localidad: null, ciudad: null };
  }
  if (cache.has(cp)) return cache.get(cp);

  let resultado = null;
  try {
    resultado = await consultarNominatim(cp);
  } catch (_) {
    resultado = null;
  }
  if (!resultado || (!resultado.localidad && !resultado.ciudad)) {
    try {
      resultado = await consultarZippopotam(cp);
    } catch (_) {
      resultado = null;
    }
  }

  const salida = {
    codigo_postal: cp,
    localidad: resultado?.localidad || null,
    ciudad: resultado?.ciudad || null,
  };
  cache.set(cp, salida);
  return salida;
}

async function completarUbicacion(datos, prefijo) {
  const localidadClave = `${prefijo}_localidad`;
  const ciudadClave = `${prefijo}_ciudad`;
  if (datos[localidadClave] && datos[ciudadClave]) return datos;
  const encontrado = await buscarCodigoPostal(datos[`${prefijo}_codigo_postal`]);
  if (!datos[localidadClave]) datos[localidadClave] = encontrado.localidad;
  if (!datos[ciudadClave]) datos[ciudadClave] = encontrado.ciudad;
  return datos;
}

async function completarUbicaciones(datos) {
  await completarUbicacion(datos, 'remitente');
  await completarUbicacion(datos, 'destinatario');
  return datos;
}

module.exports = {
  buscarCodigoPostal,
  completarUbicaciones,
};
