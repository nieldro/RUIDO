#!/bin/bash
# Se ejecuta EN EL SERVIDOR, con sudo: desempaqueta web.tgz en la carpeta de la app y la
# copia a la carpeta que lee nginx. No toca la API ni la base de datos.
#
# Uso: APP=/srv/pf WWW=/var/www/pf USUARIO=deploy sudo -E deploy/scripts/publicar.sh web.tgz
set -euo pipefail

PAQUETE="${1:?Uso: publicar.sh <web.tgz>}"
: "${APP:?Falta APP}" "${WWW:?Falta WWW}" "${USUARIO:?Falta USUARIO}"
[ -f "$PAQUETE" ] || { echo "No existe $PAQUETE" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
tar -xzf "$PAQUETE" -C "$TMP"
[ -f "$TMP/index.html" ] || { echo "El paquete no trae index.html" >&2; exit 1; }

rm -rf "$APP/web" && install -d -o "$USUARIO" -g "$USUARIO" -m 700 "$APP/web"
cp -a "$TMP/." "$APP/web/"
chown -R "$USUARIO:$USUARIO" "$APP/web"

install -d -m 755 "$WWW"
find "$WWW" -mindepth 1 -delete
cp -a "$APP/web/." "$WWW/"
chown -R root:root "$WWW"
chmod -R a+rX "$WWW"
echo "Publicado en $WWW"
