#requires -Version 5.1
<#
  Smoke test de una web con el CLI de chrome-devtools (sin el agente).

  Uso:
    .\test-web.ps1 -Url "https://mi-sitio.com"
    .\test-web.ps1 -Url "https://mi-sitio.com" -PageId 1 -Stop
    .\test-web.ps1 -Url "https://mi-sitio.com" -Dispositivo mobile

  Deja en automa\reportes\<fecha>-<host>\: snapshot, screenshot, consola,
  red y auditoria Lighthouse, mas un resumen.txt.
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$Url,
  [int]$PageId = 1,
  [ValidateSet("mobile", "desktop")]
  [string]$Dispositivo = "mobile",
  [string]$OutDir,
  [switch]$AutoConnect = $true,
  [switch]$Stop
)

$ErrorActionPreference = "Stop"
$env:CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS = "1"

$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$cli = Join-Path $repo "chrome-devtools-mcp\node_modules\chrome-devtools-mcp\out\Default\gen\src\bin\chrome-devtools.js"
if (-not (Test-Path -LiteralPath $cli)) {
  throw "No encuentro el CLI en: $cli"
}

if (-not $OutDir) {
  $hostNombre = ([Uri]$Url).Host -replace "[^a-zA-Z0-9.-]", "_"
  $fecha = Get-Date -Format "yyyy-MM-dd_HHmmss"
  $OutDir = Join-Path $repo "automa\reportes\$fecha-$hostNombre"
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Invoke-Cli {
  param([string[]]$CliArgs, [string]$GuardarComo)
  $salida = & node $cli @CliArgs 2>&1 | Out-String
  if ($GuardarComo) {
    Set-Content -LiteralPath (Join-Path $OutDir $GuardarComo) -Value $salida -Encoding UTF8
  }
  return $salida
}

$resumen = New-Object System.Collections.Generic.List[string]
$resumen.Add("Smoke test: $Url")
$resumen.Add("Fecha: $(Get-Date -Format 's')")
$resumen.Add("Dispositivo: $Dispositivo")
$resumen.Add("Salida: $OutDir")
$resumen.Add("")

Write-Host "Iniciando daemon de chrome-devtools..." -ForegroundColor Cyan
if ($AutoConnect) {
  Invoke-Cli -CliArgs @("start", "--autoConnect", "--headless=false") | Out-Null
} else {
  Invoke-Cli -CliArgs @("start", "--headless=false") | Out-Null
}

Write-Host "Navegando a $Url ..." -ForegroundColor Cyan
$nav = Invoke-Cli -CliArgs @("navigate_page", "$PageId", "--url", $Url, "--timeout", "30000") -GuardarComo "navegacion.txt"
$resumen.Add("[navegacion] " + ($nav.Trim() -split "`n" | Select-Object -First 1))

Write-Host "Tomando snapshot..." -ForegroundColor Cyan
Invoke-Cli -CliArgs @("take_snapshot", "$PageId", "--filePath", (Join-Path $OutDir "snapshot.txt")) | Out-Null

Write-Host "Capturando pantalla..." -ForegroundColor Cyan
Invoke-Cli -CliArgs @("take_screenshot", "$PageId", "--fullPage", "true", "--filePath", (Join-Path $OutDir "screenshot.png")) | Out-Null

Write-Host "Revisando consola..." -ForegroundColor Cyan
$consola = Invoke-Cli -CliArgs @("list_console_messages", "$PageId", "--types", "error", "--output-format", "json") -GuardarComo "consola.json"
$erroresConsola = ([regex]::Matches($consola, '"level"\s*:\s*"error"')).Count
$resumen.Add("[consola] errores detectados: $erroresConsola")

Write-Host "Revisando red..." -ForegroundColor Cyan
$red = Invoke-Cli -CliArgs @("list_network_requests", "$PageId", "--output-format", "json") -GuardarComo "red.json"
$fallidos = ([regex]::Matches($red, '"status"\s*:\s*(4\d\d|5\d\d)')).Count
$resumen.Add("[red] requests con estado 4xx/5xx: $fallidos")

Write-Host "Corriendo Lighthouse ($Dispositivo)..." -ForegroundColor Cyan
Invoke-Cli -CliArgs @("lighthouse_audit", "$PageId", "--mode", "navigation", "--device", $Dispositivo, "--outputDirPath", $OutDir) -GuardarComo "lighthouse.txt" | Out-Null
$resumen.Add("[lighthouse] reporte en $OutDir")

if ($Stop) {
  Invoke-Cli -CliArgs @("stop") | Out-Null
  $resumen.Add("[daemon] detenido")
}

$resumenPath = Join-Path $OutDir "resumen.txt"
$resumen | Set-Content -LiteralPath $resumenPath -Encoding UTF8

Write-Host ""
Write-Host "Listo. Resumen:" -ForegroundColor Green
$resumen | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "Carpeta: $OutDir" -ForegroundColor DarkGray
