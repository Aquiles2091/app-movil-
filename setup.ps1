# Configura el proyecto Flutter (plataformas android/ios + dependencias)
# Ejecutar en PowerShell desde esta carpeta: .\setup.ps1

$ErrorActionPreference = "Stop"
$projectDir = $PSScriptRoot
Set-Location $projectDir

function Get-FlutterExe {
    if (Get-Command flutter -ErrorAction SilentlyContinue) {
        return "flutter"
    }
    $candidates = @(
        $env:FLUTTER_HOME,
        "$env:LOCALAPPDATA\flutter",
        "C:\flutter",
        "C:\src\flutter",
        "$env:USERPROFILE\flutter",
        "$env:USERPROFILE\development\flutter"
    ) | Where-Object { $_ -and (Test-Path "$_\bin\flutter.bat") }

    foreach ($root in $candidates) {
        return Join-Path $root "bin\flutter.bat"
    }
    return $null
}

$flutter = Get-FlutterExe
if (-not $flutter) {
    Write-Host ""
    Write-Host "No se encontro Flutter en el PATH." -ForegroundColor Red
    Write-Host "Opciones:"
    Write-Host "  1. Cierra y vuelve a abrir Cursor (para cargar el PATH nuevo)"
    Write-Host "  2. Define la ruta: `$env:FLUTTER_HOME = 'C:\ruta\a\flutter'"
    Write-Host "  3. Ejecuta manualmente: C:\ruta\a\flutter\bin\flutter.bat create ."
    exit 1
}

Write-Host "Usando: $flutter" -ForegroundColor Cyan
& $flutter --version
Write-Host ""

Write-Host "Generando carpetas android/ios..." -ForegroundColor Cyan
& $flutter create --project-name albaran_paquetes .

Write-Host "Descargando dependencias..." -ForegroundColor Cyan
& $flutter pub get

Write-Host "Comprobando entorno..." -ForegroundColor Cyan
& $flutter doctor

Write-Host ""
Write-Host "Listo. Para ejecutar la app:" -ForegroundColor Green
Write-Host "  flutter run"
Write-Host "  (o F5 en Cursor con la configuracion de depuracion)"
