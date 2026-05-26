# Configurar Android Studio para Flutter

Android Studio ya está instalado en tu PC. Falta el **asistente inicial** para descargar el SDK y crear un emulador.

## Paso 1: Primera apertura de Android Studio

1. Abre el menú Inicio y busca **Android Studio**.
2. Si Windows pide permisos de administrador, acepta (solo en la instalación).
3. En el asistente de bienvenida:
   - **Standard** (instalación estándar)
   - Acepta las licencias cuando aparezcan
   - Espera a que descargue el **Android SDK** (puede tardar varios minutos)

## Paso 2: Comprobar Flutter

Abre PowerShell o la terminal de Cursor:

```powershell
flutter doctor --android-licenses
```

Escribe `y` para aceptar cada licencia.

Luego:

```powershell
flutter doctor
```

Debe aparecer **Android toolchain** con ✓.

## Paso 3: Crear un emulador (AVD)

En Android Studio:

1. **More Actions** → **Virtual Device Manager** (o icono del teléfono con Android)
2. **Create Device**
3. Elige un modelo (ej. **Pixel 7**)
4. Descarga una imagen del sistema (recomendado: **API 34** o superior, x86_64)
5. **Finish** y pulsa ▶ para iniciar el emulador

## Paso 4: Ejecutar la app de albaranes

Con el emulador encendido:

```powershell
cd albaran_paquetes
flutter devices
flutter run
```

## Teléfono físico (alternativa)

1. En el móvil: **Ajustes** → **Opciones de desarrollador** → activar **Depuración USB**
2. Conecta el cable USB
3. Acepta “Permitir depuración” en el teléfono
4. `flutter devices` debe listar tu dispositivo

## Variables de entorno (si Flutter no encuentra el SDK)

Ruta habitual del SDK:

```
%LOCALAPPDATA%\Android\Sdk
```

En PowerShell (sesión actual):

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:Path += ";$env:ANDROID_HOME\platform-tools;$env:ANDROID_HOME\cmdline-tools\latest\bin"
flutter config --android-sdk $env:ANDROID_HOME
```

Para dejarlo permanente: **Configuración de Windows** → **Sistema** → **Acerca de** → **Configuración avanzada del sistema** → **Variables de entorno** → variable de usuario `ANDROID_HOME` con esa ruta.

## Solución de problemas

| Problema | Solución |
|----------|----------|
| `Unable to locate Android SDK` | Completa el paso 1 y ejecuta `flutter config --android-sdk` |
| Licencias pendientes | `flutter doctor --android-licenses` |
| No hay dispositivos | Inicia el emulador o conecta el teléfono con depuración USB |
| Modo desarrollador (symlinks) | `start ms-settings:developers` y activa **Modo de desarrollador** |
