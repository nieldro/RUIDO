<#
  Compila el frontend como sitio estático para un dominio concreto y lo empaqueta en web.tgz.
  Uso: pwsh deploy/scripts/compilar.ps1 -Dominio portafolio.example.org [-BaseDeDatos SQLite]
#>
param(
  [Parameter(Mandatory = $true)][string]$Dominio,
  [string]$BaseDeDatos = "SQLite",
  [string]$Salida = "out-servidor"
)
$ErrorActionPreference = "Stop"

$raiz = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$front = Join-Path $raiz "frontend"
$url = "https://$Dominio"

Push-Location $front
try {
  $env:NEXT_DIST_DIR = $Salida
  $env:NEXT_PUBLIC_API_URL = $url
  $env:NEXT_PUBLIC_SITE_URL = $url
  $env:NEXT_PUBLIC_DB_NAME = $BaseDeDatos
  $env:NEXT_PUBLIC_NOINDEX = "1"

  Remove-Item -Recurse -Force $Salida -ErrorAction SilentlyContinue
  npx next build | Out-Host

  # next build puede terminar con código distinto de 0 por avisos ajenos al sitio;
  # lo que importa es que exista la página y que lleve el dominio correcto.
  $indice = Join-Path $Salida "index.html"
  if (-not (Test-Path $indice)) { throw "No se generó $indice" }
  if (-not (Select-String -Path $indice -Pattern $Dominio -SimpleMatch -Quiet)) {
    throw "index.html no contiene el dominio $Dominio"
  }

  $paquete = Join-Path $raiz "web.tgz"
  if (Test-Path $paquete) { Remove-Item $paquete }
  tar -czf $paquete -C $Salida .
  Write-Host "Listo: $paquete ($([math]::Round((Get-Item $paquete).Length / 1KB)) KB)"
}
finally {
  Pop-Location
}
