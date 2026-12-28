# Albarán Paquetes

Sistema de entregas con **app de oficina** y **app móvil** conectadas a la misma API y base de datos PostgreSQL.

La oficina da de alta las entregas (a mano o con Excel). Cada registro genera un número de albarán único (`ALB-00000001`, …) que se imprime en impresora térmica y se pega al paquete. Un administrador asigna el servicio a un mensajero. El mensajero entra en la app móvil y ve solo los servicios que tiene asignados: escanea el código, consulta los datos y sube evidencias de la visita.

## Qué hace cada parte

| Pieza | Uso |
|-------|-----|
| Oficina (navegador) | Alta manual, carga Excel, alta de mensajeros, asignación de servicios, incidencias, visitas, evidencias e impresión de etiqueta |
| App móvil Flutter | El mensajero ve sus servicios asignados, escanea el albarán, consulta datos y sube fotos, firma y documento |
| API Node + PostgreSQL | Numeración única, persistencia compartida y endpoints de facturación |

## Campos de cada entrega

**Remitente:** nombre, dirección, código postal, localidad, ciudad, teléfono y correo.

**Destinatario:** nombre, dirección, código postal, localidad, ciudad, teléfono, correo, incidencia y número de visitas realizadas.

Al escribir un código postal español de 5 cifras, la oficina completa localidad y ciudad. Se pueden corregir a mano si hace falta.

**Evidencias desde el móvil:** foto de registro (cuando hay incidencia), firma de quien recibe y datos de la persona que recibe.

## Requisitos

1. Node.js 18+
2. PostgreSQL
3. Flutter SDK 3.16+ para la app móvil

## Arranque local

```bash
cd server
cp .env.example .env
# Editar DATABASE_URL y PORT
npm install
npm start
```

La oficina queda en la misma URL de la API, por ejemplo `http://127.0.0.1:3847`.

Usuarios de prueba:

- Administrador: `ADM001` / `admin`
- Mensajero: `MSG001` / `1234`

App móvil:

```bash
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3847
```

Para probar la app móvil en el navegador, en el mismo origen que la oficina:

```bash
flutter build web --base-href /movil/ --dart-define=API_URL=
```

Con la API en marcha, la app queda en `http://127.0.0.1:3847/movil/`.

En un teléfono físico use la IP del ordenador o la URL de Render.

## Flujo de trabajo

1. En oficina, entre como administrador y cree la entrega o importe un Excel (hay plantilla descargable).
2. Si hace falta, cree el mensajero en **Mensajeros**.
3. Asigne el servicio al mensajero al crear la entrega o desde el detalle del albarán.
4. Abra el albarán e imprima la etiqueta térmica en papel gap de 100 × 150 mm. La etiqueta lleva el logo, el QR de la web, remitente, destinatario, servicio, peso, bultos, código postal y código de barras.
5. Pegue la etiqueta al paquete.
6. En la app móvil, el mensajero entra con su usuario. El inicio muestra **Mis servicios** y **Escanear albarán**; también puede introducir el número. Un servicio sin asignar, o asignado a otro mensajero, no se abre.
7. En el detalle, la dirección y el teléfono del destinatario aparecen arriba, con **Llamar** y **Mapa**. Remitente y paquete quedan plegados. Las acciones de visita, incidencia y entrega quedan fijas abajo. Si hay incidencia, tome la foto de registro y guarde la incidencia. Si entrega, indique quién recibe, firme y confirme la entrega.
8. En oficina, abra el mismo albarán para ver las evidencias.

## Excel

La plantilla incluye estas columnas:

`remitente_nombre`, `remitente_direccion`, `remitente_codigo_postal`, `remitente_localidad`, `remitente_ciudad`, `remitente_telefono`, `remitente_correo`, `destinatario_nombre`, `destinatario_direccion`, `destinatario_codigo_postal`, `destinatario_localidad`, `destinatario_ciudad`, `destinatario_telefono`, `destinatario_correo`, `numero_bultos`, `numero_referencia`, `tipo_servicio`, `tipo_paquete`, `incidencia`, `numero_visitas`, `peso`.

También se aceptan alias habituales como `cp`, `telefono` o `email` para el destinatario.

## Despliegue

Guía de Render: [docs/RENDER_DEPLOY.md](docs/RENDER_DEPLOY.md)

La API aplica el esquema al arrancar, incluidos los campos nuevos de remitente, destinatario, visitas, incidencias y evidencias.

## Endpoints principales

| Método | Ruta | Uso |
|--------|------|-----|
| POST | `/api/auth/login` | Acceso de oficina y móvil |
| GET | `/api/albaranes` | Listado y búsqueda. El mensajero solo ve los servicios asignados |
| POST | `/api/albaranes` | Alta de entrega |
| PATCH | `/api/albaranes/:id/asignar` | El administrador asigna el servicio a un mensajero |
| GET | `/api/usuarios` | Listado de usuarios (administrador) |
| POST | `/api/usuarios` | Alta de mensajero (administrador) |
| POST | `/api/albaranes/importar` | Carga Excel |
| GET | `/api/albaranes/plantilla-excel` | Plantilla `.xlsx` |
| GET | `/api/albaranes/numero/:numero` | Consulta al escanear |
| GET | `/api/albaranes/:id/etiqueta` | Etiqueta térmica |
| POST | `/api/albaranes/:id/visita` | Sumar visita |
| POST | `/api/albaranes/:id/evidencias` | Subir foto, firma o documento |
| GET | `/api/albaranes/pendientes/:numeroCliente` | Facturación |
| PATCH | `/api/albaranes/facturar` | Marcar facturados |

## Licencia

Uso interno del proyecto.
