# Cambios

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). El proyecto no usa versiones numeradas: se agrupa por fecha.

## 2026-12-10

### Agregado
- Sección «Otros proyectos» dentro de Modelo (es y en): Brío, ParkSpotter, FlexFitness (Cuerpix), el portafolio de Michelle y Red de Cuidadores, cada uno con su stack real y enlace al repo cuando es público.

### Corregido
- README: el conteo de pruebas estaba desactualizado (13 → 21 en el frontend, 86 → 96 en el backend).
- Dependencias del frontend: Next.js 16.4.2 → 16.5.1 y `eslint-config-next` a la par (vulnerabilidad moderada reportada por `npm audit`); `npm audit fix` resuelve además `cross-spawn` y `minimatch`.
- Dependencias del backend: `opentelemetry-api` fijado en 1.45.2 (CVE-2026-126360, dependencia transitiva de FastAPI).
- Dependencias del frontend: Vitest 3.2.7 → 5.1.2 (las vulnerabilidades críticas restantes, en `tinypool` y `@vitest/mocker`); `@types/node` sube a `^24` porque Vitest 5 lo exige. `npm audit` queda en 0 vulnerabilidades.

## 2026-12-04

### Cambiado
- Contenido (es y en) al día con el CV de 11/2026: bio con casi tres años, últimos semestres de Ingeniería de Sistemas e IA aplicada; stack del hero con IA aplicada.
- Herramientas: Python suma PySpark, FastAPI, scikit-learn y openpyxl; SQL suma Oracle y Snowflake; BI suma Qlik Sense y Excel avanzado; el grupo PostgreSQL pasa a «ETL y datos» (Airflow, SSIS, APIs REST y XML-RPC); Cloud alineado con el CV (Google Cloud, Azure Functions, nginx); IA suma Claude y Claude Code, Copilot y ChatGPT; «React» pasa a «Desarrollo» (Node.js, C#/.NET, GA4); Automatización suma Make, SharePoint y Apps Script. Sale dbt, que el CV no menciona.
- VISE: detalle de los 6 frentes de Power BI, de la integración sin API común y de la ejecución diaria con alertas.
- Formación: ISO/IEC 27001 (certificado previsto 11/2026). Marketeros se cuenta con periodo y resultado. El log del hero suma el −40 % en reportes críticos.
- SEO: descripción, palabras clave y datos estructurados (Qlik, IA, seguridad, estudios).
- Contacto: el correo pasa a dapt030304@gmail.com en el sitio, los datos estructurados, SECURITY, PRODUCT y el contexto del chat.
### Agregado
- Pruebas de contenido: correo único en ambos idiomas, formato de los periodos, mismos empleos en el mismo orden y herramientas sin repetir ni desbalance entre idiomas.
- El chat «Pregúntale a mi CV» conoce las habilidades, VISE, Marketeros e ISO 27001 actualizados.

## 2026-11-20

### Agregado
- `deploy/`: plantillas (nginx, systemd, TLS, `.env`) y scripts para publicar en un servidor propio: renderizar, compilar, publicar, verificar, respaldar y rotar el nombre de host.
- Guía `docs/despliegue-servidor-propio.md`: qué significa ocultar el sitio, recuperarlo si borran la carpeta servida, registros y privacidad, límites y lista de comprobación.
- Pruebas de `/api/health` (cuatro casos).
### Cambiado
- Backend: modo `GITHUB_PUBLIC` (sin token) y `GITHUB_FEATURED`; `/api/health` informa si el chat está disponible.
- Frontend: textos que dicen la base de datos real del despliegue, chat apagado con una frase honesta, cotización que cae al correo si nadie la recibe, `noindex` opcional.
- Animaciones más ligeras: tarjetas sin rotar, grano más pequeño, capas propias para títulos y cinta, canvas a dpr 1,25 y cifras que se asientan antes.
## 2026-10-31

### Agregado
- Pruebas unitarias del frontend con Vitest: `timeAgo` y coherencia entre los diccionarios `es`/`en` y `services.json`.
- `robots.txt`, `sitemap.xml` y `manifest.webmanifest` generados al compilar.
- CI del backend (`pytest`) y pasos de tipos y pruebas en el flujo de GitHub Pages.
- Dependabot mensual, `SECURITY.md`, `CONTRIBUTING.md`, `CODEOWNERS` y plantillas de issue y de pull request.
- Documentación en `docs/`: arquitectura del frontend y guía de despliegue.
- `.editorconfig`, `.gitattributes`, `.nvmrc` y `.python-version`.

### Cambiado
- README del frontend: comandos, variables y estructura reales en lugar del texto de `create-next-app`.
- ESLint ignora las compilaciones alternativas `out-*`; `.gitignore` las cubre todas.

### Eliminado
- SVG de ejemplo de `create-next-app` que nada usaba.

## 2026-10-22

- Primera versión pública: sitio estático (Next.js), backend FastAPI, CV descargable sin teléfono y flujo de GitHub Pages.
