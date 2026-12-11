#requires -Version 5.1
<#
  Inicia Chrome listo para que chrome-devtools MCP lo controle.

  Modos:
    real    -> Usa tu perfil real de Chrome (con tus sesiones). Requiere cerrar
               Chrome primero para que el puerto de depuracion quede activo.
    aislado -> Perfil aparte en .chrome-automa (no toca tu perfil principal).
               Volves a iniciar sesion una vez y queda guardada.

  Despues, apunta el MCP al navegador con:
    --browserUrl http://127.0.0.1:9222
  o simplemente usa --autoConnect con Chrome 144+ y chrome://inspect.
#>
param(
  [ValidateSet("real", "aislado")]
  [string]$Modo = "real",
  [int]$Puerto = 9222,
  [int]$Ancho = 1440,
  [int]$Alto = 900
)

$ErrorActionPreference = "Stop"

function Get-ChromePath {
  $candidatos = @(
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
  )
  foreach ($c in $candidatos) { if (Test-Path -LiteralPath $c) { return $c } }
  $reg = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" -ErrorAction SilentlyContinue
  if ($reg -and (Test-Path -LiteralPath $reg.'(default)')) { return $reg.'(default)' }
  throw "No encontre chrome.exe. Pasa la ruta manualmente editando el script."
}

$chrome = Get-ChromePath
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

if ($Modo -eq "real") {
  $procesos = Get-Process chrome -ErrorAction SilentlyContinue
  if ($procesos) {
    Write-Host "Hay Chrome abierto. Para usar el perfil real con depuracion, cerra TODAS las ventanas de Chrome y volve a correr este script." -ForegroundColor Yellow
    Write-Host "Alternativa rapida: usa el modo aislado:  .\iniciar-chrome.ps1 -Modo aislado" -ForegroundColor Yellow
    Write-Host "O usa --autoConnect con Chrome 144+: abri chrome://inspect/#remote-debugging y activa la depuracion remota." -ForegroundColor Yellow
    exit 1
  }
  $userData = "$env:LOCALAPPDATA\Google\Chrome\User Data"
} else {
  $userData = Join-Path $repo ".chrome-automa"
  New-Item -ItemType Directory -Force -Path $userData | Out-Null
}

$chromeArgs = @(
  "--remote-debugging-port=$Puerto",
  "--user-data-dir=$userData",
  "--window-size=$Ancho,$Alto",
  "--no-first-run",
  "--no-default-browser-check"
)

Write-Host "Iniciando Chrome ($Modo) en puerto $Puerto..." -ForegroundColor Cyan
Start-Process -FilePath $chrome -ArgumentList $chromeArgs | Out-Null
Start-Sleep -Seconds 2

try {
  $json = Invoke-RestMethod -Uri "http://127.0.0.1:$Puerto/json/version" -TimeoutSec 5
  Write-Host "OK. Chrome depurable en http://127.0.0.1:$Puerto" -ForegroundColor Green
  Write-Host ("WebSocket: " + $json.webSocketDebuggerUrl) -ForegroundColor DarkGray
} catch {
  Write-Host "Chrome arranco pero el puerto $Puerto no responde todavia. Espera unos segundos." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Config MCP recomendada para este navegador:" -ForegroundColor Cyan
Write-Host ('  "args": ["/c","npx","-y","chrome-devtools-mcp@latest","--browserUrl","http://127.0.0.1:' + $Puerto + '"]')
if ($Modo -eq "aislado") {
  Write-Host ("Perfil aislado en: " + $userData) -ForegroundColor DarkGray
  Write-Host "Inicia sesion una vez en cada red social; queda guardada en ese perfil." -ForegroundColor DarkGray
}
