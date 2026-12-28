# Despliegue en Render (PostgreSQL + API)

Los albaranes y usuarios se guardan en **PostgreSQL** en Render. La app de oficina, la app móvil y la **app de facturación** usan la misma API REST.

## Arquitectura

```
Oficina (navegador)       ──HTTP──►  API Node (Render Web Service)
App Flutter (mensajeros)  ──HTTP──►         │
App Facturación           ──HTTP──►         │
                                            ▼
                                    PostgreSQL (Render)
```

Al abrir la URL de la API en el navegador se carga la oficina de albaranes.

## 1. Crear base de datos en Render

1. Entra en [render.com](https://render.com) → **New** → **PostgreSQL**.
2. Nombre: `albaran-db` (plan Free para pruebas).
3. Copia la **Internal Database URL** o **External Database URL**.

## 2. Desplegar la API

### Opción A: Blueprint (recomendado)

1. Sube el repo a GitHub.
2. En Render: **New** → **Blueprint** → conecta el repo.
3. Usa el archivo `render.yaml` de la raíz del proyecto.
4. Render creará la base de datos y el servicio `albaran-paquetes-api`.

### Opción B: Manual

1. **New** → **Web Service** → conecta el repo.
2. **Root Directory**: `server`
3. **Build Command**: `npm install`
4. **Start Command**: `npm start`
5. Variables de entorno:
   - `DATABASE_URL` = URL de PostgreSQL
   - `API_KEY` = clave secreta (para la app de facturación)

Al arrancar, la API ejecuta el esquema SQL y crea usuarios demo (`MSG001` / `ADM001`).

## 3. Probar la API

Sustituya `TU-API` por su URL (ej. `https://albaran-paquetes-api.onrender.com`):

```bash
curl https://TU-API/api/health
curl https://TU-API/api/albaranes/siguiente-numero
```

## 4. Configurar la app Flutter

Edite `lib/config/api_config.dart` o compile con:

```bash
flutter run --dart-define=API_URL=https://TU-API.onrender.com
```

- **Emulador Android + API local**: `http://10.0.2.2:3000` (requiere API en el PC: `cd server && npm install && npm start`).
- **Producción**: siempre `https://...onrender.com`.

## 5. Endpoints para la app de facturación

| Método | Ruta | Uso |
|--------|------|-----|
| GET | `/api/albaranes/pendientes/:numeroCliente` | Albaranes sin facturar de un cliente |
| PATCH | `/api/albaranes/facturar` | Marcar como facturados (`body: { "ids": [1,2,3] }`) |
| GET | `/api/albaranes/cliente/:numeroCliente` | Historial del cliente |

Si definió `API_KEY` en Render, envíe el header:

```
X-Api-Key: su_clave_secreta
```

## 6. Desarrollo local

```bash
cd server
cp .env.example .env
# Editar DATABASE_URL (PostgreSQL local o Render External URL)
npm install
npm run migrate
npm start
```

La API escucha en `http://localhost:3000`.

## Tablas principales

- **usuarios**: login mensajeros / administradores
- **albaranes**: todos los envíos (`facturado = false` hasta cobrar)
- **secuencia_albaran**: números `ALB-00000001`, etc.
