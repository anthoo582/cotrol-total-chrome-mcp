#requires -Version 5.1
<#
  Copia las skills de automa\skills a la carpeta de skills de Claude Code
  (por defecto ~\.claude\skills) para que el agente las detecte.

  Uso:
    .\instalar-skills.ps1
    .\instalar-skills.ps1 -Destino "C:\otra\ruta\skills"
#>
param(
  [string]$Destino = (Join-Path $HOME ".claude\skills"),
  [switch]$Force
)

$ErrorActionPreference = "Stop"
$origen = Join-Path (Split-Path -Parent $PSScriptRoot) "skills"
if (-not (Test-Path -LiteralPath $origen)) {
  throw "No encuentro las skills en: $origen"
}

New-Item -ItemType Directory -Force -Path $Destino | Out-Null

Get-ChildItem -LiteralPath $origen -Directory | ForEach-Object {
  $destinoSkill = Join-Path $Destino $_.Name
  if ((Test-Path -LiteralPath $destinoSkill) -and -not $Force) {
    Write-Host "Existe, se omite: $($_.Name)  (usá -Force para reemplazar)" -ForegroundColor Yellow
    return
  }
  if (Test-Path -LiteralPath $destinoSkill) { Remove-Item -LiteralPath $destinoSkill -Recurse -Force }
  Copy-Item -LiteralPath $_.FullName -Destination $destinoSkill -Recurse -Force
  Write-Host "Instalada: $($_.Name) -> $destinoSkill" -ForegroundColor Green
}

Write-Host ""
Write-Host "Listo. Reiniciá la sesión de Claude para que tome las skills nuevas." -ForegroundColor Cyan
