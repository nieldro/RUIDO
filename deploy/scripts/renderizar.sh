#!/bin/bash
# Reemplaza los marcadores @X@ de deploy/**/*.plantilla con las variables de entorno
# y escribe los archivos resultantes (sin la extensión) en la carpeta de salida.
#
# Uso: DOMINIO=... NOMBRE=... APP=... WWW=... USUARIO=... CORREO=... PUERTO=8061 ETC=/etc/x \
#        deploy/scripts/renderizar.sh salida/
set -euo pipefail

SALIDA="${1:?Uso: renderizar.sh <carpeta-de-salida>}"
AQUI="$(cd "$(dirname "$0")/.." && pwd)"

for v in DOMINIO NOMBRE APP WWW USUARIO CORREO PUERTO ETC; do
  [ -n "${!v:-}" ] || { echo "Falta la variable $v" >&2; exit 1; }
done

esc() { printf '%s' "$1" | sed -e 's/[\/&#]/\\&/g'; }

mkdir -p "$SALIDA"
find "$AQUI" -name '*.plantilla' | while read -r origen; do
  destino="$SALIDA/$(basename "${origen%.plantilla}")"
  # Los servicios y logs llevan el prefijo del NOMBRE para no chocar con otros sitios.
  case "$(basename "$origen")" in
    api.service.*|cert.service.*|cert.timer.*) destino="$SALIDA/${NOMBRE}-$(basename "${origen%.plantilla}")" ;;
    sitio.conf.*) destino="$SALIDA/${NOMBRE}.conf" ;;
  esac
  sed -e "s#@DOMINIO@#$(esc "$DOMINIO")#g" -e "s#@NOMBRE@#$(esc "$NOMBRE")#g" \
      -e "s#@APP@#$(esc "$APP")#g"         -e "s#@WWW@#$(esc "$WWW")#g" \
      -e "s#@USUARIO@#$(esc "$USUARIO")#g" -e "s#@CORREO@#$(esc "$CORREO")#g" \
      -e "s#@PUERTO@#$(esc "$PUERTO")#g"   -e "s#@ETC@#$(esc "$ETC")#g" \
      "$origen" > "$destino"
  case "$destino" in *.sh) chmod 755 "$destino" ;; esac
  echo "  $destino"
done

if grep -rn '@[A-Z]\+@' "$SALIDA" >/dev/null 2>&1; then
  echo "Quedaron marcadores sin reemplazar:" >&2
  grep -rn '@[A-Z]\+@' "$SALIDA" >&2
  exit 1
fi
