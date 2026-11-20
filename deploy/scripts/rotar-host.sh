#!/bin/bash
# Se ejecuta EN EL SERVIDOR, con sudo: cambia el nombre de host público sin cortar el sitio.
# Primero emite el certificado nuevo; solo si sale bien cambia el servidor virtual y el .env.
# Si algo falla antes de ese punto, no se modifica nada.
#
# Uso: APP=... ETC=... NOMBRE=... CORREO=... sudo -E deploy/scripts/rotar-host.sh <dominio-viejo> <dominio-nuevo>
# Después hay que recompilar el frontend con el dominio nuevo (compilar.ps1) y publicarlo.
set -euo pipefail

VIEJO="${1:?Uso: rotar-host.sh <dominio-viejo> <dominio-nuevo>}"
NUEVO="${2:?Falta el dominio nuevo}"
: "${APP:?Falta APP}" "${ETC:?Falta ETC}" "${NOMBRE:?Falta NOMBRE}" "${CORREO:?Falta CORREO}"
VHOST="/etc/nginx/sites-enabled/$NOMBRE.conf"
TS="$(date +%Y%m%d-%H%M)"

cp -a "$VHOST" "$VHOST.antes-rotar-$TS.bak"
cp -a "$ETC" "$ETC.antes-rotar-$TS.bak"

if ! lego --path "$ETC/lego" --accept-tos --email "$CORREO" --key-type ec256 \
          --tls --tls.port 127.0.0.1:8444 -d "$NUEVO" run; then
  echo "No se pudo emitir el certificado; no se cambió nada." >&2
  exit 1
fi
install -m 644 "$ETC/lego/certificates/$NUEVO.crt" "$ETC/tls/fullchain.pem"
install -m 600 "$ETC/lego/certificates/$NUEVO.key" "$ETC/tls/privkey.pem"

sed -i "s#$VIEJO#$NUEVO#g" "$VHOST" "$ETC/renovar.sh" "$ETC/instalar-cert.sh"
sed -i "s#^ALLOWED_ORIGINS=.*#ALLOWED_ORIGINS=https://$NUEVO#" "$APP/backend/.env"

if ! nginx -t; then
  cp -a "$VHOST.antes-rotar-$TS.bak" "$VHOST"
  echo "nginx -t falló; servidor virtual restaurado." >&2
  exit 1
fi
systemctl reload nginx
systemctl restart "$NOMBRE-api"
rm -f "$ETC/lego/certificates/$VIEJO."*
echo "Host rotado a $NUEVO. Falta recompilar y publicar el frontend."
