#!/bin/bash
# Se ejecuta EN EL SERVIDOR, con sudo: guarda en un solo .tgz lo que no se puede regenerar
# (base de datos, .env, servicios, servidor virtual y certificados). El sitio compilado no
# hace falta: se vuelve a generar con compilar.ps1.
#
# Uso: APP=/srv/pf ETC=/etc/pf NOMBRE=pf sudo -E deploy/scripts/respaldar.sh /root/respaldos
set -euo pipefail

DESTINO="${1:?Uso: respaldar.sh <carpeta-destino>}"
: "${APP:?Falta APP}" "${ETC:?Falta ETC}" "${NOMBRE:?Falta NOMBRE}"

mkdir -p "$DESTINO"
chmod 700 "$DESTINO"
ARCHIVO="$DESTINO/$NOMBRE-$(date +%Y%m%d-%H%M).tgz"

# La base se copia con el comando de SQLite para no llevarse una escritura a medias.
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if command -v sqlite3 >/dev/null && [ -f "$APP/data/portfolio.db" ]; then
  sqlite3 "$APP/data/portfolio.db" ".backup '$TMP/portfolio.db'"
else
  cp -a "$APP/data/portfolio.db" "$TMP/portfolio.db"
fi

tar -czf "$ARCHIVO" \
  -C "$TMP" portfolio.db \
  "$APP/backend/.env" \
  "/etc/systemd/system/$NOMBRE-api.service" \
  "/etc/systemd/system/$NOMBRE-cert.service" \
  "/etc/systemd/system/$NOMBRE-cert.timer" \
  "/etc/nginx/sites-enabled/$NOMBRE.conf" \
  "$ETC" 2>/dev/null
chmod 600 "$ARCHIVO"
echo "Respaldo: $ARCHIVO"
