const estado = {
  usuario: JSON.parse(sessionStorage.getItem('oficina_usuario') || 'null'),
  entregas: [],
  detalle: null,
  mensajeros: [],
  mapa: null,
  marcador: null,
  recorrido: null,
  gpsTimer: null,
};

const loginVista = document.getElementById('login-vista');
const appVista = document.getElementById('app-vista');

function mostrarError(el, mensaje) {
  el.hidden = !mensaje;
  el.textContent = mensaje || '';
}

async function api(path, options = {}) {
  const respuesta = await fetch(path, { credentials: 'same-origin', ...options });
  const tipo = respuesta.headers.get('content-type') || '';
  const cuerpo = tipo.includes('application/json') ? await respuesta.json() : await respuesta.text();
  if (!respuesta.ok) {
    const mensaje = cuerpo && cuerpo.error ? cuerpo.error : 'No se pudo completar la operación';
    throw new Error(mensaje);
  }
  return cuerpo;
}

function etiquetaEstado(valor) {
  return {
    pendiente: 'Pendiente',
    en_reparto: 'En reparto',
    entregado: 'Entregado',
    incidencia: 'Incidencia',
  }[valor] || valor || 'Pendiente';
}

function escaparHtml(valor) {
  return String(valor ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function pintarSesion() {
  const autenticado = Boolean(estado.usuario);
  loginVista.hidden = autenticado;
  appVista.hidden = !autenticado;
  if (autenticado) {
    document.getElementById('usuario-actual').textContent =
      `${estado.usuario.nombre} · ${estado.usuario.numero_mensajero}`;
  }
}

async function prepararAcceso() {
  const altaForm = document.getElementById('alta-form');
  const loginForm = document.getElementById('login-form');
  try {
    const estadoAcceso = await api('/api/auth/estado');
    altaForm.hidden = !estadoAcceso.necesita_alta;
    loginForm.hidden = Boolean(estadoAcceso.necesita_alta);
  } catch (_) {
    altaForm.hidden = true;
    loginForm.hidden = false;
  }
}

function detenerSeguimientoGps() {
  if (estado.gpsTimer) {
    clearInterval(estado.gpsTimer);
    estado.gpsTimer = null;
  }
}

function cambiarVista(nombre) {
  document.querySelectorAll('.panel').forEach((panel) => {
    panel.hidden = panel.id !== `vista-${nombre}`;
  });
  document.querySelectorAll('.nav-btn').forEach((btn) => {
    btn.classList.toggle('active', btn.dataset.vista === nombre);
  });
  if (nombre !== 'detalle') detenerSeguimientoGps();
}

function limpiarMapa() {
  if (!estado.mapa) return;
  if (estado.marcador) {
    estado.mapa.removeLayer(estado.marcador);
    estado.marcador = null;
  }
  if (estado.recorrido) {
    estado.mapa.removeLayer(estado.recorrido);
    estado.recorrido = null;
  }
}

function asegurarMapa() {
  if (estado.mapa || typeof L === 'undefined') return estado.mapa;
  estado.mapa = L.map('mapa-seguimiento').setView([40.4168, -3.7038], 12);
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(estado.mapa);
  return estado.mapa;
}

function textoHora(valor) {
  if (!valor) return '';
  const fecha = new Date(valor);
  if (Number.isNaN(fecha.getTime())) return '';
  return fecha.toLocaleString('es-ES');
}

async function actualizarSeguimientoGps() {
  if (!estado.detalle) return;
  const caja = document.getElementById('gps-estado');
  try {
    const datos = await api(`/api/albaranes/${estado.detalle.id}/seguimiento`);
    if (!datos.mensajero) {
      limpiarMapa();
      caja.textContent = 'Asigna un mensajero para ver el seguimiento GPS.';
      return;
    }
    if (!datos.ultima) {
      limpiarMapa();
      caja.textContent = `${datos.mensajero.nombre} todavía no ha enviado ubicación.`;
      return;
    }
    const mapa = asegurarMapa();
    if (!mapa) {
      caja.textContent = 'No se pudo cargar el mapa.';
      return;
    }
    const punto = [datos.ultima.latitud, datos.ultima.longitud];
    if (!estado.marcador) {
      estado.marcador = L.marker(punto).addTo(mapa);
    } else {
      estado.marcador.setLatLng(punto);
    }
    const linea = (datos.recorrido || []).map((item) => [item.latitud, item.longitud]);
    if (estado.recorrido) mapa.removeLayer(estado.recorrido);
    if (linea.length > 1) {
      estado.recorrido = L.polyline(linea, { color: '#1565c0', weight: 4 }).addTo(mapa);
    }
    mapa.setView(punto, Math.max(mapa.getZoom(), 15));
    setTimeout(() => mapa.invalidateSize(), 50);
    const antiguedad = Date.now() - new Date(datos.ultima.creado_en).getTime();
    const reciente = antiguedad < 2 * 60 * 1000;
    caja.textContent = `${datos.mensajero.nombre} · última ubicación ${textoHora(datos.ultima.creado_en)}${reciente ? '' : ' · sin actualización reciente'}`;
  } catch (error) {
    caja.textContent = error.message;
  }
}

function iniciarSeguimientoGps() {
  detenerSeguimientoGps();
  actualizarSeguimientoGps();
  estado.gpsTimer = setInterval(actualizarSeguimientoGps, 10000);
}

function filaTexto(etiqueta, valor) {
  return `<div><dt>${escaparHtml(etiqueta)}</dt><dd>${escaparHtml(valor || '—')}</dd></div>`;
}

async function cargarEntregas() {
  const q = document.getElementById('busqueda').value.trim();
  const query = q ? `?q=${encodeURIComponent(q)}` : '';
  estado.entregas = await api(`/api/albaranes${query}`);
  const cuerpo = document.getElementById('tabla-entregas');
  const vacia = document.getElementById('tabla-vacia');
  vacia.hidden = estado.entregas.length > 0;
  cuerpo.innerHTML = estado.entregas.map((item) => `
    <tr>
      <td><strong>${escaparHtml(item.numero_albaran)}</strong><br><span class="muted">${escaparHtml(item.numero_referencia || '')}</span></td>
      <td>${escaparHtml(item.destinatario_nombre || item.nombre_destinatario || '—')}<br><span class="muted">${escaparHtml(item.destinatario_direccion || '')} ${escaparHtml(item.destinatario_codigo_postal || '')}</span></td>
      <td>${escaparHtml(item.remitente_nombre || item.numero_cliente || '—')}</td>
      <td>${escaparHtml(item.numero_visitas || 0)}</td>
      <td><span class="badge ${escaparHtml(item.estado || 'pendiente')}">${escaparHtml(etiquetaEstado(item.estado))}</span></td>
      <td>${escaparHtml(item.repartidor_nombre || 'Sin asignar')}</td>
      <td><button class="ghost" data-abrir="${escaparHtml(item.id)}">Abrir</button></td>
    </tr>
  `).join('');
}

function imagenSrc(base64) {
  if (!base64) return '';
  const valor = String(base64).trim();
  const coincidencia = valor.match(/^data:image\/(png|jpeg|jpg|webp);base64,([A-Za-z0-9+/=]+)$/i);
  if (coincidencia) {
    return `data:image/${coincidencia[1].toLowerCase()};base64,${coincidencia[2]}`;
  }
  if (!/^[A-Za-z0-9+/=]+$/.test(valor)) return '';
  if (valor.startsWith('iVBOR')) return `data:image/png;base64,${valor}`;
  if (valor.startsWith('UklGR')) return `data:image/webp;base64,${valor}`;
  if (valor.startsWith('/9j/')) return `data:image/jpeg;base64,${valor}`;
  return '';
}

function pintarGaleria(detalle) {
  const piezas = [];
  const tiposEvidencia = new Set((detalle.evidencias || []).map((ev) => ev.tipo));
  if (detalle.firma_destinatario && !tiposEvidencia.has('firma')) {
    piezas.push({ tipo: 'Firma', imagen: detalle.firma_destinatario });
  }
  if (detalle.foto_documento && !tiposEvidencia.has('documento')) {
    piezas.push({ tipo: 'Documento de identidad', imagen: detalle.foto_documento });
  }
  (detalle.evidencias || []).forEach((ev) => {
    const nombres = {
      portal: 'Portal',
      direccion: 'Dirección',
      firma: 'Firma',
      documento: 'Documento de identidad',
      otra: 'Otra evidencia',
    };
    piezas.push({ tipo: nombres[ev.tipo] || ev.tipo, imagen: ev.imagen, nota: ev.nota });
  });

  const galeria = document.getElementById('galeria-evidencias');
  if (!piezas.length) {
    galeria.innerHTML = '<p class="empty">La app móvil todavía no ha subido fotos, firma ni documento.</p>';
    return;
  }
  galeria.innerHTML = piezas.map((pieza) => `
    <figure>
      <img src="${imagenSrc(pieza.imagen)}" alt="${escaparHtml(pieza.tipo)}">
      <figcaption>${escaparHtml(pieza.tipo)}${pieza.nota ? ` · ${escaparHtml(pieza.nota)}` : ''}</figcaption>
    </figure>
  `).join('');
}

async function abrirDetalle(id) {
  document.getElementById('seguimiento-ok').hidden = true;
  estado.detalle = await api(`/api/albaranes/${id}`);
  const d = estado.detalle;
  document.getElementById('detalle-numero').textContent = d.numero_albaran;
  document.getElementById('detalle-meta').textContent =
    `${etiquetaEstado(d.estado)} · ${d.numero_bultos} bulto(s) · ${d.tipo_servicio} · ${d.tipo_paquete}${d.peso ? ` · ${d.peso}` : ''}`;
  document.getElementById('detalle-remitente').innerHTML = [
    filaTexto('Nombre', d.remitente_nombre),
    filaTexto('Dirección', d.remitente_direccion),
    filaTexto('Código postal', d.remitente_codigo_postal),
    filaTexto('Localidad', d.remitente_localidad),
    filaTexto('Ciudad', d.remitente_ciudad),
    filaTexto('Teléfono', d.remitente_telefono),
    filaTexto('Correo', d.remitente_correo),
  ].join('');
  document.getElementById('detalle-destinatario').innerHTML = [
    filaTexto('Nombre', d.destinatario_nombre || d.nombre_destinatario),
    filaTexto('Dirección', d.destinatario_direccion),
    filaTexto('Código postal', d.destinatario_codigo_postal),
    filaTexto('Localidad', d.destinatario_localidad),
    filaTexto('Ciudad', d.destinatario_ciudad),
    filaTexto('Teléfono', d.destinatario_telefono),
    filaTexto('Correo', d.destinatario_correo),
    filaTexto('ID / documento', d.id_destinatario),
  ].join('');
  document.getElementById('detalle-seguimiento').innerHTML = [
    filaTexto('Visitas', String(d.numero_visitas || 0)),
    filaTexto('Peso', d.peso),
    filaTexto('Incidencia', d.incidencia),
    filaTexto('Origen', d.origen),
    filaTexto('Registrado por', d.usuario_nombre),
    filaTexto('Mensajero', d.repartidor_nombre),
  ].join('');
  document.getElementById('detalle-incidencia').value = d.incidencia || '';
  document.getElementById('detalle-visitas').value = d.numero_visitas || 0;
  document.getElementById('detalle-peso').value = d.peso || '';
  document.getElementById('detalle-estado').value = d.estado || 'pendiente';
  document.getElementById('asignacion-ok').hidden = true;
  await cargarMensajeros();
  pintarSelectMensajeros(document.getElementById('detalle-repartidor'), d.repartidor_id);
  pintarGaleria(d);
  cambiarVista('detalle');
  iniciarSeguimientoGps();
}

function pintarSelectMensajeros(select, seleccionado) {
  const actual = seleccionado == null ? '' : String(seleccionado);
  select.innerHTML = '<option value="">Sin asignar</option>' + estado.mensajeros.map((item) => (
    `<option value="${escaparHtml(item.id)}"${String(item.id) === actual ? ' selected' : ''}>${escaparHtml(item.nombre)} · ${escaparHtml(item.numero_mensajero)}</option>`
  )).join('');
}

async function cargarMensajeros() {
  const usuarios = await api('/api/usuarios');
  estado.mensajeros = usuarios.filter((item) => item.rol === 'mensajero');
  pintarSelectMensajeros(document.getElementById('nueva-repartidor'), '');
  const cuerpo = document.getElementById('tabla-mensajeros');
  cuerpo.innerHTML = usuarios.map((item) => `
    <tr>
      <td>${escaparHtml(item.numero_mensajero)}</td>
      <td>${escaparHtml(item.nombre)}</td>
      <td>${escaparHtml(item.rol === 'administrador' ? 'Administrador' : 'Mensajero')}</td>
    </tr>
  `).join('');
}

document.getElementById('alta-form').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const error = document.getElementById('alta-error');
  mostrarError(error, '');
  const password = document.getElementById('alta-password').value;
  if (password !== document.getElementById('alta-password-2').value) {
    mostrarError(error, 'Las contraseñas no coinciden');
    return;
  }
  try {
    estado.usuario = await api('/api/auth/alta-inicial', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        nombre: document.getElementById('alta-nombre').value.trim(),
        numero_mensajero: document.getElementById('alta-usuario').value.trim(),
        password,
      }),
    });
    sessionStorage.setItem('oficina_usuario', JSON.stringify(estado.usuario));
    pintarSesion();
    cambiarVista('listado');
    await cargarMensajeros();
    await cargarEntregas();
  } catch (e) {
    mostrarError(error, e.message);
  }
});

async function entrarComoAdministrador(usuario) {
  if (usuario.rol !== 'administrador') {
    try {
      await api('/api/auth/logout', { method: 'POST' });
    } catch (_) {
      // La sesión del mensajero no debe quedar abierta en la oficina.
    }
    throw new Error('La oficina es para administradores. El mensajero entra desde la app móvil.');
  }
  estado.usuario = usuario;
  sessionStorage.setItem('oficina_usuario', JSON.stringify(estado.usuario));
  pintarSesion();
  cambiarVista('listado');
  await cargarMensajeros();
  await cargarEntregas();
}

document.getElementById('login-form').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const error = document.getElementById('login-error');
  mostrarError(error, '');
  try {
    const usuario = await api('/api/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        numero_mensajero: document.getElementById('login-usuario').value.trim(),
        password: document.getElementById('login-password').value,
      }),
    });
    await entrarComoAdministrador(usuario);
  } catch (e) {
    mostrarError(error, e.message);
  }
});

document.getElementById('btn-salir').addEventListener('click', async () => {
  try {
    await api('/api/auth/logout', { method: 'POST' });
  } catch (_) {
    // Aunque falle el cierre remoto, se limpia la sesión local.
  }
  estado.usuario = null;
  sessionStorage.removeItem('oficina_usuario');
  pintarSesion();
  prepararAcceso();
});

document.querySelectorAll('.nav-btn').forEach((btn) => {
  btn.addEventListener('click', async () => {
    cambiarVista(btn.dataset.vista);
    if (btn.dataset.vista === 'listado') await cargarEntregas();
    if (btn.dataset.vista === 'nueva' || btn.dataset.vista === 'mensajeros') await cargarMensajeros();
  });
});

document.getElementById('btn-refrescar').addEventListener('click', cargarEntregas);
document.getElementById('busqueda').addEventListener('input', () => {
  clearTimeout(window._busquedaTimer);
  window._busquedaTimer = setTimeout(cargarEntregas, 250);
});

document.getElementById('tabla-entregas').addEventListener('click', async (evento) => {
  const boton = evento.target.closest('[data-abrir]');
  if (boton) await abrirDetalle(boton.dataset.abrir);
});

document.getElementById('form-entrega').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const error = document.getElementById('form-error');
  mostrarError(error, '');
  const datos = Object.fromEntries(new FormData(evento.target).entries());
  datos.origen = 'oficina';
  datos.tipo_operacion = 'entrega';
  datos.usuario_id = estado.usuario.id;
  datos.usuario_numero = estado.usuario.numero_mensajero;
  datos.usuario_nombre = estado.usuario.nombre;
  datos.usuario_rol = estado.usuario.rol;
  datos.numero_bultos = Number(datos.numero_bultos || 1);
  datos.numero_visitas = Number(datos.numero_visitas || 0);
  try {
    const repartidorId = datos.repartidor_id;
    delete datos.repartidor_id;
    const creado = await api('/api/albaranes', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(datos),
    });
    if (repartidorId) {
      await api(`/api/albaranes/${creado.id}/asignar`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ repartidor_id: Number(repartidorId) }),
      });
    }
    evento.target.reset();
    await abrirDetalle(creado.id);
  } catch (e) {
    mostrarError(error, e.message);
  }
});

document.getElementById('form-excel').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const archivo = document.getElementById('archivo-excel').files[0];
  const resultado = document.getElementById('excel-resultado');
  const cuerpo = new FormData();
  cuerpo.append('archivo', archivo);
  cuerpo.append('usuario_id', estado.usuario.id);
  cuerpo.append('usuario_numero', estado.usuario.numero_mensajero);
  cuerpo.append('usuario_nombre', estado.usuario.nombre);
  cuerpo.append('usuario_rol', estado.usuario.rol);
  try {
    const data = await api('/api/albaranes/importar', { method: 'POST', body: cuerpo });
    resultado.hidden = false;
    resultado.innerHTML = `
      <h3>Importación terminada</h3>
      <p>Se crearon <strong>${data.creados}</strong> albaranes únicos.</p>
      ${data.errores.length ? `<p class="error">${data.errores.map((e) => `Fila ${escaparHtml(e.fila)}: ${escaparHtml(e.error)}`).join('<br>')}</p>` : ''}
      <ul>${data.albaranes.map((a) => `<li>${escaparHtml(a.numero_albaran)} · ${escaparHtml(a.destinatario_nombre || '')} · <a href="/api/albaranes/${escaparHtml(a.id)}/etiqueta" target="_blank" rel="noopener">Imprimir etiqueta</a></li>`).join('')}</ul>
    `;
  } catch (e) {
    resultado.hidden = false;
    resultado.innerHTML = `<p class="error">${e.message}</p>`;
  }
});

document.getElementById('btn-volver').addEventListener('click', async () => {
  cambiarVista('listado');
  await cargarEntregas();
});

document.getElementById('btn-imprimir').addEventListener('click', () => {
  if (!estado.detalle) return;
  window.open(`/api/albaranes/${estado.detalle.id}/etiqueta`, '_blank');
});

document.getElementById('btn-asignar').addEventListener('click', async () => {
  if (!estado.detalle) return;
  const valor = document.getElementById('detalle-repartidor').value;
  try {
    await api(`/api/albaranes/${estado.detalle.id}/asignar`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ repartidor_id: valor ? Number(valor) : null }),
    });
    await abrirDetalle(estado.detalle.id);
    const ok = document.getElementById('asignacion-ok');
    ok.hidden = false;
    ok.textContent = valor
      ? 'Servicio asignado. El mensajero lo verá en la app móvil.'
      : 'El servicio quedó sin asignar.';
  } catch (e) {
    window.alert(e.message);
  }
});

document.getElementById('form-mensajero').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  const error = document.getElementById('mensajero-error');
  mostrarError(error, '');
  const datos = Object.fromEntries(new FormData(evento.target).entries());
  try {
    await api('/api/usuarios', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        nombre: datos.nombre,
        numero_mensajero: datos.numero_mensajero,
        password: datos.password,
        rol: 'mensajero',
      }),
    });
    evento.target.reset();
    await cargarMensajeros();
  } catch (e) {
    mostrarError(error, e.message);
  }
});

document.getElementById('form-seguimiento').addEventListener('submit', async (evento) => {
  evento.preventDefault();
  if (!estado.detalle) return;
  await api(`/api/albaranes/${estado.detalle.id}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      incidencia: document.getElementById('detalle-incidencia').value,
      numero_visitas: Number(document.getElementById('detalle-visitas').value || 0),
      peso: document.getElementById('detalle-peso').value,
      estado: document.getElementById('detalle-estado').value,
    }),
  });
  await abrirDetalle(estado.detalle.id);
  const ok = document.getElementById('seguimiento-ok');
  ok.hidden = false;
});

function enlazarCodigoPostal(prefijo) {
  const formulario = document.getElementById('form-entrega');
  const cp = formulario.elements[`${prefijo}_codigo_postal`];
  const localidad = formulario.elements[`${prefijo}_localidad`];
  const ciudad = formulario.elements[`${prefijo}_ciudad`];
  let ultimoCp = '';

  async function completar() {
    const valor = String(cp.value || '').trim();
    if (!/^\d{5}$/.test(valor) || valor === ultimoCp) return;
    ultimoCp = valor;
    try {
      const datos = await api(`/api/codigos-postales/${valor}`);
      if (!localidad.value.trim() || localidad.dataset.auto === '1') {
        localidad.value = datos.localidad || '';
        localidad.dataset.auto = '1';
      }
      if (!ciudad.value.trim() || ciudad.dataset.auto === '1') {
        ciudad.value = datos.ciudad || '';
        ciudad.dataset.auto = '1';
      }
    } catch (_) {
      // Si el código postal no se resuelve, se puede escribir a mano.
    }
  }

  cp.addEventListener('blur', completar);
  cp.addEventListener('change', completar);
  localidad.addEventListener('input', () => { localidad.dataset.auto = '0'; });
  ciudad.addEventListener('input', () => { ciudad.dataset.auto = '0'; });
}

enlazarCodigoPostal('remitente');
enlazarCodigoPostal('destinatario');

pintarSesion();
prepararAcceso();
if (estado.usuario) {
  entrarComoAdministrador(estado.usuario).catch(() => {
    estado.usuario = null;
    sessionStorage.removeItem('oficina_usuario');
    pintarSesion();
    prepararAcceso();
  });
}
