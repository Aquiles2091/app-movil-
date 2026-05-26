# Albarán Paquetes (Flutter)

App móvil para **recepción y entrega de paquetes** con albarán electrónico. Los datos se guardan en **PostgreSQL en Render** vía API REST, compartida con la **app de facturación** (cobro por cliente).

Guía de despliegue del servidor: [docs/RENDER_DEPLOY.md](docs/RENDER_DEPLOY.md)

## Funcionalidades (v1)

| Campo | Descripción |
|-------|-------------|
| Número de albarán | Secuencial automático (`ALB-00000001`, …) |
| Número de cliente | Texto libre |
| Número de referencia | Texto libre |
| Número de bultos | Entero ≥ 1 |
| Tipo de operación | Recepción / Entrega |
| Tipo de servicio | Express 12 h, Normal 24 h, Estándar sin tiempo |
| Tipo de paquete | Local, Nacional, Internacional |

## Requisitos

1. [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.16+)
2. Extensiones **Dart** y **Flutter** en Cursor/VS Code
3. Para **móvil Android**: Android Studio + SDK (`flutter doctor` debe marcar Android en verde)
4. Para **probar en Windows**: Visual Studio con workload *Desktop development with C++* y **Modo desarrollador** activado (Configuración → Privacidad y seguridad → Para desarrolladores)

## Instalación y ejecución

Abre una terminal en la carpeta del proyecto (PowerShell o la terminal integrada de Cursor) y ejecuta:

```powershell
cd albaran_paquetes
flutter pub get
flutter run
```

Dispositivos detectados en tu PC (ejemplo):

| Plataforma | Comando |
|------------|---------|
| Windows | `flutter run -d windows` (requiere Visual Studio + Modo desarrollador) |
| Chrome | `flutter run -d chrome` (la BD SQLite no funciona en web) |
| Android | `flutter run` con emulador o teléfono USB |

El script `setup.ps1` genera las carpetas `android/` e `ios/`, descarga dependencias y ejecuta `flutter doctor`.

Si acabas de instalar Flutter y Cursor no reconoce el comando, **cierra y vuelve a abrir Cursor** para que cargue el PATH actualizado.

### Depuración en Cursor

1. Extensión **Dart** y **Flutter** instaladas.
2. Conecta un emulador Android o un teléfono con depuración USB.
3. Pulsa **F5** o ejecuta la configuración `albaran_paquetes` en `.vscode/launch.json`.

### Si `flutter` no se encuentra

Añade al PATH de Windows la carpeta `bin` del SDK (ej. `C:\flutter\bin`), o define:

```powershell
$env:FLUTTER_HOME = "C:\flutter"
$env:Path += ";$env:FLUTTER_HOME\bin"
```

## Estructura del proyecto

```
lib/
├── main.dart
├── models/          # Albaran, enums
├── database/        # SQLite (sqflite)
├── repositories/    # CRUD y secuencia de albaranes
├── services/        # Reporte para facturación
└── screens/         # UI Material 3
```

## Base de datos (facturación)

Archivo: `albaran_paquetes.db` (SQLite en el dispositivo).

### Tabla `albaranes`

| Columna | Tipo | Notas |
|---------|------|--------|
| id | INTEGER | PK autoincrement |
| numero_albaran | TEXT | UNIQUE |
| numero_cliente | TEXT | Índice para reportes |
| numero_referencia | TEXT | |
| numero_bultos | INTEGER | |
| tipo_operacion | TEXT | `recepcion`, `entrega` |
| tipo_servicio | TEXT | `express12`, `normal24`, `estandar` |
| tipo_paquete | TEXT | `local`, `nacional`, `internacional` |
| fecha_creacion | TEXT | ISO 8601 |
| facturado | INTEGER | 0 = pendiente cobro, 1 = facturado |

### Consulta ejemplo (app de facturación)

```sql
SELECT *
FROM albaranes
WHERE numero_cliente = 'CLI-001'
  AND facturado = 0
ORDER BY fecha_creacion ASC;
```

En Dart (ya incluido):

```dart
final service = ReporteFacturacionService();
final resumen = await service.resumenPendientePorCliente('CLI-001');
// resumen.totalBultos, resumen.albaranes → imprimir PDF / ticket
```

Después del cobro:

```dart
await service.marcarFacturados([1, 2, 3]); // ids de albaranes
```

La app muestra la **ruta del archivo .db** en inicio → “Ruta de base de datos” (útil para copiar/exportar en fases posteriores).

## Próximos pasos sugeridos

1. **App de facturación** (segundo proyecto Flutter o escritorio) que lea la misma BD o API REST.
2. **Tarifas** por `tipo_servicio` + `tipo_paquete` para calcular importe en el reporte.
3. **Exportación** CSV/PDF y sincronización en la nube (Firebase, Supabase).
4. **Escaneo** de código de barras para referencia y cliente.
5. **Impresión térmica** Bluetooth desde la app de facturación.

## Licencia

Uso interno del proyecto.
