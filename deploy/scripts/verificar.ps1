<#
  Prueba de humo desde fuera: la portada, robots, la API, un 404 y la cabecera noindex.
  Termina con código 1 si algo falla.
  Uso: pwsh deploy/scripts/verificar.ps1 -Dominio portafolio.example.org
#>
param([Parameter(Mandatory = $true)][string]$Dominio)

$base = "https://$Dominio"
$fallos = 0

function Probar($ruta, $esperado, [switch]$ConNoindex) {
  try {
    $r = Invoke-WebRequest "$base$ruta" -UseBasicParsing -TimeoutSec 20 -MaximumRedirection 0
    $codigo = [int]$r.StatusCode
    $cabecera = [string]$r.Headers["X-Robots-Tag"]
  }
  catch {
    $codigo = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 0 }
    $cabecera = ""
    if ($codigo -eq 0) { Write-Host "FALLO $ruta -> $($_.Exception.Message)"; $script:fallos++; return }
  }
  $ok = ($codigo -eq $esperado) -and (-not $ConNoindex -or $cabecera -match "noindex")
  Write-Host ("{0,-6} {1,-14} {2} {3}" -f ($(if ($ok) { "OK" } else { "FALLO" })), $ruta, $codigo, $cabecera)
  if (-not $ok) { $script:fallos++ }
}

Probar "/" 200 -ConNoindex
Probar "/robots.txt" 200 -ConNoindex
Probar "/api/health" 200
Probar "/esta-ruta-no-existe" 404

if ($fallos -gt 0) { Write-Host "$fallos comprobación(es) fallaron"; exit 1 }
Write-Host "Todo bien"
