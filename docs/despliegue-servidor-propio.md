# Despliegue en un servidor propio

Publicación sin depender de ningún PC ni de un proveedor: nginx sirve el sitio estático, una API
FastAPI con SQLite corre local y systemd la mantiene viva. El sitio queda «escondido»: enlace directo,
sin login, fuera de buscadores (`noindex` en cabecera, `robots.txt` y meta).

Las plantillas y los scripts están en [`deploy/`](../deploy/README.md); aquí se explica cómo encajan.
En todo el documento `<DOMINIO>`, `<APP>`, `<WWW>`, `<USUARIO>` y `<NOMBRE>` son los valores de cada instalación.

## Piezas

| Qué | Dónde |
| --- | --- |
| Fuente (build + backend) | `<APP>/{web,backend,data}` |
| Sitio servido | `<WWW>` (copia de `<APP>/web`; nginx no tiene por qué leer la carpeta del usuario) |
| API | `<NOMBRE>-api.service`: FastAPI + SQLite, solo `127.0.0.1:<PUERTO>` |
| Base de datos | `<APP>/data/portfolio.db` (SQLite) |
| Configuración de la API | `<APP>/backend/.env` (modo 600) |
| nginx | `/etc/nginx/sites-enabled/<NOMBRE>.conf` (estático + `/api/` a la API, SSE sin buffer) |
| Certificado | `lego` con TLS-ALPN-01 en `<ETC>`; lo renueva `<NOMBRE>-cert.timer` a diario |

La API no guarda la IP en claro. Si delante de nginx hay un reparto de tráfico a nivel TCP, a la app
todo cliente le llega como `127.0.0.1`: los límites por hora (`ASK_RATE_LIMIT`, `QUOTE_RATE_LIMIT`)
pasan a ser globales y el panel no tiene país.

## Configuración de la API (`.env`)

Plantilla en `deploy/env/backend.env.plantilla`. Lo esencial:

```
DATABASE_URL=sqlite:///<APP>/data/portfolio.db
ALLOWED_ORIGINS=https://<DOMINIO>
RATE_LIMIT_SALT=<64 hex aleatorios>
TRUSTED_PROXY_HOPS=1
GITHUB_USER=<usuario>
GITHUB_PUBLIC=true      # sin token: API REST pública + página pública de contribuciones
GITHUB_FEATURED=a,b,c   # repos que se muestran, además de los del topic `portfolio`
```

Para activar lo que falta, sin tocar el código: `ANTHROPIC_API_KEY` (chat «Pregúntale a mi CV»),
`N8N_QUOTE_WEBHOOK` (aviso de cotizaciones; sin él el formulario abre el correo con el mensaje listo)
y `GITHUB_TOKEN` (más cuota). Después: `sudo systemctl restart <NOMBRE>-api`.

## Redesplegar el sitio

```powershell
pwsh deploy/scripts/compilar.ps1 -Dominio <DOMINIO>      # genera web.tgz con el dominio ya incrustado
# copiar web.tgz al servidor y, allí:
APP=<APP> WWW=<WWW> USUARIO=<USUARIO> sudo -E deploy/scripts/publicar.sh web.tgz
pwsh deploy/scripts/verificar.ps1 -Dominio <DOMINIO>
```

`-BaseDeDatos SQLite` (valor por defecto del script) hace que la sección «Tú eres el dataset» diga la
base que de verdad usa este despliegue. En Railway o Fly con PostgreSQL se compila sin esa variable.

## Redesplegar la API

Subir `backend/app` y `requirements.txt`, extraer en `<APP>/backend`, `chown` al usuario del servicio y
`sudo systemctl restart <NOMBRE>-api`. Sin `--reload`, y con `--no-access-log` para que uvicorn no escriba IPs.
## Ocultar el sitio

«Escondido» aquí significa no aparecer en buscadores ni en listados, no ser secreto:
- `X-Robots-Tag: noindex, nofollow, noarchive` en cada respuesta de nginx, además de `robots.txt` y `<meta name="robots">` (se compila con `NEXT_PUBLIC_NOINDEX=1`).
- Un nombre de host que no se pueda adivinar (por ejemplo 10 caracteres aleatorios) y que no diga el proyecto.
- Carpetas con nombres neutros; las que contienen la fuente y la base, con modo 700.
- Ni el dominio, ni rutas, ni usuarios reales en el repositorio público: por eso `deploy/` solo trae plantillas.

Los certificados de Let's Encrypt quedan en los registros públicos de transparencia con su nombre de
host; un nombre aleatorio evita que alguien lo encuentre por el nombre del proyecto, no que lo vea quien
mire esos registros.
## Rotar el nombre de host

Sirve para cambiar un nombre que ya se conoce. El orden importa y `deploy/scripts/rotar-host.sh` lo respeta:

1. Respaldar el servidor virtual y `<ETC>`.
2. Emitir el certificado del nombre nuevo **antes** de tocar nada; si falla, no se cambió nada.
3. Cambiar `server_name`, las rutas de certificado, los scripts de renovación y `ALLOWED_ORIGINS`.
4. `nginx -t`; si falla, restaurar el servidor virtual.
5. Recargar nginx, reiniciar la API y recompilar el frontend con el nombre nuevo (`NEXT_PUBLIC_API_URL` queda incrustada en la compilación).

El enlace viejo deja de funcionar: hay que avisar a quien lo tenga.
## Si borran la carpeta servida

Es lo que pasa cuando alguien limpia la carpeta que lee nginx: el sitio responde 404 pero la API, el
servidor virtual y el certificado siguen vivos. No hace falta reinstalar nada:

1. `pwsh deploy/scripts/compilar.ps1 -Dominio <DOMINIO>` (la fuente del frontend está en el repositorio).
2. Subir `web.tgz` y correr `publicar.sh`.
3. `pwsh deploy/scripts/verificar.ps1 -Dominio <DOMINIO>`.

La base de datos no vive en esa carpeta; con `respaldar.sh` se guarda aparte.
## Registros y privacidad

- uvicorn corre con `--no-access-log`; la API guarda un HMAC de la IP con sal propia, nunca la IP.
- nginx sí registra accesos (`<NOMBRE>-access.log`), con la IP que ve nginx. Si no se quieren, `access_log off;` en el servidor virtual.
- Los nombres de los archivos de registro llevan el prefijo neutro `<NOMBRE>`, y logrotate los rota junto con los demás de nginx.
- Cualquier cuenta con `sudo` puede leer `journalctl`, `/var/log/auth.log` y los archivos de systemd: ocultar un servicio no borra lo que el propio sistema registra, y no se debe intentar editar esos registros.
## Límites conocidos

- Con un reparto TCP por SNI delante de nginx, todo cliente IPv4 llega como `127.0.0.1`: los límites por hora son globales y el panel no muestra país.
- El chat necesita `ANTHROPIC_API_KEY`; sin ella `/api/health` devuelve `chat: false` y la página lo muestra apagado.
- Sin `GITHUB_TOKEN` hay menos cuota; con `GITHUB_PUBLIC=true` solo se leen datos públicos.
- Si el repositorio tiene el despliegue de Vercel conectado a `main`, cada push a `main` publica también esa copia (sin backend propio).
- `rotar-host.sh` y `respaldar.sh` se probaron por partes; conviene un ensayo con un nombre de prueba antes de usarlos en el sitio real.
## Lista de comprobación

- [ ] `https://<DOMINIO>/` responde 200 y trae `X-Robots-Tag: noindex`.
- [ ] `/robots.txt` responde 200 y prohíbe todo.
- [ ] `/api/health` devuelve `{"ok": true, "chat": ...}`.
- [ ] Una ruta inexistente responde 404 con la página 404 del sitio.
- [ ] `systemctl is-active <NOMBRE>-api <NOMBRE>-cert.timer` da `active` en ambos.
- [ ] `sudo nginx -t` sin errores.
- [ ] El certificado vence en más de 30 días (`openssl s_client -connect <DOMINIO>:443 -servername <DOMINIO> </dev/null | openssl x509 -noout -enddate`).
- [ ] Hay un respaldo reciente de la base (`deploy/scripts/respaldar.sh`).
- [ ] `git grep` en el repositorio no encuentra el dominio, el usuario ni rutas reales del servidor.

`deploy/scripts/verificar.ps1` automatiza las cuatro primeras.