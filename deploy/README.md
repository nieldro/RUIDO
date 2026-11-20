# deploy/

Plantillas y scripts para publicar el portafolio en un servidor propio (nginx + systemd + SQLite),
sin depender de ningún PC ni de un proveedor. Nada de aquí contiene nombres, rutas ni direcciones
reales: todo se parametriza con marcadores `@ASI@` que `scripts/renderizar.sh` reemplaza.

| Carpeta | Qué hay |
| --- | --- |
| `nginx/` | Servidor virtual (estático + `/api/` hacia la API, con SSE sin buffer) y un fragmento de cabeceras |
| `systemd/` | La API (`uvicorn`), y el servicio y el temporizador que renuevan el certificado |
| `tls/` | Renovación con `lego` (reto TLS-ALPN-01) y el gancho que instala el certificado |
| `env/` | Plantilla del `.env` del backend |
| `scripts/` | Compilar, publicar, verificar, respaldar, renderizar plantillas y rotar el nombre de host |

## Marcadores

| Marcador | Significado | Ejemplo |
| --- | --- | --- |
| `@DOMINIO@` | Nombre de host público | `portafolio.example.org` |
| `@NOMBRE@` | Prefijo corto para servicios y carpetas | `pf` |
| `@APP@` | Carpeta con `backend/`, `data/` y `web/` | `/srv/pf` |
| `@WWW@` | Carpeta que lee nginx | `/var/www/pf` |
| `@USUARIO@` | Usuario que corre la API | `deploy` |
| `@CORREO@` | Correo de la cuenta ACME | `yo@example.org` |
| `@PUERTO@` | Puerto local de la API | `8061` |
| `@ETC@` | Carpeta de configuración y TLS | `/etc/pf` |

## Flujo

```
export DOMINIO=... NOMBRE=... APP=... WWW=... USUARIO=... CORREO=... PUERTO=8061 ETC=/etc/$NOMBRE
deploy/scripts/renderizar.sh salida/          # genera los archivos sin la extensión .plantilla
pwsh deploy/scripts/compilar.ps1 -Dominio $DOMINIO
# copiar web.tgz y salida/ al servidor, instalar, y luego:
sudo deploy/scripts/publicar.sh web.tgz
pwsh deploy/scripts/verificar.ps1 -Dominio $DOMINIO
```

Detalle y casos especiales en [`docs/despliegue-servidor-propio.md`](../docs/despliegue-servidor-propio.md).
