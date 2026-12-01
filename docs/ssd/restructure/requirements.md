# Requisitos — SDD-001

## 1. Contexto (hechos verificados)

### 1.1 Repo `set/doodle/aws-lambda`

- URL: `https://git.digitalharbor.us/set/doodle/aws-lambda.git` (rama por defecto `main`, último cambio 2026-11-11).
- Estructura actual del repo comparada con este proyecto:

| Carpeta en el repo | Carpeta local actual | Lambda en Terraform | Tipo |
|---|---|---|---|
| `generate-thumbnails-from-image` | `thumbnail-from-img` | `generateThumbnailsFromImage-{env}` | ZIP |
| `generate-thumbnails-from-pdf` | `thumbnail-from-pdf` | `generateThumbnailsFromPdf-{env}` | ZIP |
| `split-pdf-to-images` | `split-pdf` | `SET-{env}-splitPdfToImages` | ZIP |
| `generate-pdf-from-ms` | `ms-to-pdf` | `SET-{env}-Doodle-ConvertMsDocToPdf` | Docker |
| `generate-pdf-from-html` | `html-to-pdf` | `SET-{env}-Doodle-ConvertHtmlToPdf` | Docker |
| `generate-pdf-from-image` | — (nueva) | — (no existe en Terraform) | ZIP (usa PIL) |
| `layers/generate-thumbnails` | — | `layer-thumbnail-{env}` | `dockerfile` + `generate-layer.sh` |

- El código de las Lambdas Python ahora está en `lambda_function.py`, ya no en `index.py`. Terraform usa el handler `index.lambda_handler`, así que **las Lambdas ZIP fallarían con el código nuevo**.
- `mise.toml` fija Python `3.14`. El `CHANGELOG.md` (29-09-2026) documenta la migración a python3.14: `pillow==12.3.0`, `pymupdf==1.28.2` y `import pymupdf` en lugar de `import fitz`.
- El `.gitignore` del repo ignora `*.zip` y `*.bat`.
- `generate-pdf-from-image` se invoca directamente con el evento `{bucket_name, source_key, dest_key}`; no usa SQS.

### 1.2 Layer Python 3.14

- Archivo: `C:\Users\AbelCopa\Downloads\SET-Doodle-pillow-pymupdf-a58eebc5-f23c-4762-ba01-3ab03c6ae403.zip` (34 MB, 398 archivos).
- Contenido: `python/` con binarios `cpython-314-x86_64-linux-gnu`, `pillow-12.3.0` y `pymupdf-1.28.2`. Coincide con el CHANGELOG del repo.
- El layer que está hoy en `infrastructure-dh/externalResource/layer_thumbnail.zip` es `cpython-310` (Pillow 11.3.0, PyMuPDF 1.26.0).

### 1.3 Terraform

- Con el provider `hashicorp/aws` 5.100.0, `terraform validate` **rechaza `python3.14`** (el último valor aceptado es `python3.13`). Hace falta el provider 6.x (la última versión es 6.73.0).
- Elementos con "dh" en el nombre:
  - Carpetas: `infrastructure-dh/`, `lambdas-code-dh/`, `deploy-dh/`, `deploy-dh-sh/`.
  - Recursos: el rol `role-dh-lambda-{env}` y el bucket `s3-demo-sds-dh-{env}`.
- En `externalResource/terraform-policy.json`, el sid `LambdaScoped` no cubre `SET-*-splitPdfToImages`, porque solo incluye `generateThumbnails*` y `SET-*-Doodle-*`. Es un bug.

### 1.4 Estado local

- `lambdas-code-dh/` contiene una copia antigua del código (con `index.py`) y no está versionada.
- `lambdas-code-dh/ms-to-pdf/fonts/` tiene 29 fuentes Aptos (5.7 MB). No están en el repo y el `COPY fonts/` del Dockerfile está comentado, así que hoy no se usan.

## 2. Objetivos

| # | Objetivo |
|---|---|
| O1 | Estructura de carpetas que admita varios proyectos de Terraform, sin depender del prefijo "dh" |
| O2 | Setup inicial (`.sh` y `.bat`) que prepare el entorno y clone el repo de lambdas |
| O3 | Carpetas de lambdas y scripts con los mismos nombres que el repo |
| O4 | Bucket S3 nuevo `dh-set-{env}-doodle`, gestionado por Terraform, que elimina los objetos a los 2 días |
| O7 | Funciones Lambda con los nombres oficiales (`SET-LE-…`) y creación de `SET-LE-PDF-FROM-IMAGE` |
| O5 | Scripts de build/deploy adaptados a la estructura nueva del repo |
| O6 | Lambdas Python y layer en Python 3.14 |

## 3. Fuera de alcance

- Cambiar de emulador (Floci ↔ nuevo emulador de AWS); sigue como pendiente aparte.
- Cambiar la versión de Python dentro de las imágenes Docker (siguen en `ubuntu:22.04`).
- Cambiar el código de las Lambdas (pertenece al repo `aws-lambda`).

## 4. Requisitos

### R1 — Estructura multi-proyecto (O1)
- **R1.1** Cada proyecto vive en su propia carpeta, con su infraestructura, sus scripts y su código.
- **R1.2** Los componentes comunes (`docker-compose.yml`, la lógica compartida de scripts y la documentación general) no llevan el nombre de ningún proyecto.
- **R1.3** Los archivos se mueven con `git mv` para conservar el historial.
- **R1.4** Añadir un proyecto nuevo no obliga a modificar los archivos de otro proyecto.

**Aceptación**
- [ ] No queda ninguna carpeta con sufijo `-dh` en la raíz.
- [ ] `git log --follow` sobre un archivo movido muestra su historial anterior.
- [ ] `docker compose config -q` termina sin errores.

### R2 — Setup inicial (O2)
- **R2.1** Existen `setup.sh` (Linux/WSL) y `setup.bat` (Windows), y hacen lo mismo.
- **R2.2** Comprueba que estén `docker`, `docker compose` y `git`. Si falta alguno, termina con un mensaje claro.
- **R2.3** Si no existe `.env`, lo crea a partir de `.env.example`. Si ya existe, no lo toca.
- **R2.4** Si la carpeta de lambdas no existe, clona el repo de lambdas (URL y rama configurables por proyecto).
- **R2.5** Si la carpeta ya es un repo git, ejecuta `git pull --ff-only`.
- **R2.6** Si la carpeta existe pero no es un repo git, termina con error **sin borrar nada**.
- **R2.7** Deja el layer listo para Terraform (el origen depende de la decisión D4).
- **R2.8** Al terminar, muestra los pasos siguientes.

**Aceptación**
- [ ] Al ejecutarlo dos veces seguidas, la segunda solo hace `pull` y termina con código 0.
- [ ] Con una carpeta de lambdas que no es un repo git, termina con código distinto de 0 y la carpeta queda intacta.
- [ ] No sobrescribe un `.env` existente.

### R3 — Nombres alineados con el repo (O3)
- **R3.1** Las carpetas de código son exactamente las del repo (se usa el clone tal cual).
- **R3.2** El mapeo `carpeta del repo → función Lambda → tipo (zip|docker)` está definido en **un solo lugar** por proyecto.
- **R3.3** Las funciones Lambda usan los nombres de [decisions.md › D3](decisions.md): `SET-<env_label>-…`.
- **R3.4** `env_label` se define en el `terraform.tfvars` de cada ambiente: dev → `LE`, staging → `STAGING`, prod → `PROD`. Terraform y los scripts lo leen de ahí.
- **R3.5** El resto de los recursos se nombran según [resources.md](resources.md) (D10).

**Aceptación**
- [ ] Ningún script contiene `thumbnail-from-img`, `thumbnail-from-pdf`, `split-pdf`, `ms-to-pdf` ni `html-to-pdf`.
- [ ] En dev, `aws lambda list-functions` muestra exactamente las 6 funciones `SET-LE-…`.

### R4 — Bucket S3 (O4)
- **R4.1** Recurso nuevo `bucket = "dh-set-${var.environment}-doodle"`, gestionado por Terraform.
- **R4.2** Ciclo de vida: expiración de objetos a los **2 días**. En dev y staging aplica a todo el bucket; en prod, solo al prefijo `share/`. Se configura con la variable `lifecycle_prefix` en cada tfvars (`""` = todo el bucket).
- **R4.3** `terraform-policy.json` y la documentación usan el nombre nuevo.
- **R4.4** El bucket real existente (no gestionado por Terraform) no se toca.

**Aceptación**
- [ ] `terraform plan` en dev muestra la creación de `dh-set-dev-doodle` con la regla de expiración de 2 días.
- [ ] En dev, `aws s3api get-bucket-lifecycle-configuration` devuelve `Expiration.Days = 2`, sin filtro de prefijo.
- [ ] El `plan` de prod muestra la regla con `filter.prefix = "share/"`.
- [ ] No queda ninguna referencia a `s3-demo-sds-dh`.

### R5 — Build y deploy (O5)
- **R5.1** El ZIP de cada Lambda Python se **regenera en cada deploy** a partir de `lambda_function.py`.
- **R5.2** Los artefactos de build se guardan fuera del clone y git los ignora.
- **R5.3** Las Lambdas ZIP usan el handler `lambda_function.lambda_handler`.
- **R5.4** El contexto de build de las Lambdas Docker es la carpeta del repo.
- **R5.5** Se mantienen el parámetro de ambiente (`dev|staging|prod`), el menú y el comportamiento por `target_env` (Floci o AWS con push a ECR).
- **R5.6** Los `.bat` y los `.sh` generan los mismos comandos.

**Aceptación**
- [ ] Si se modifica `lambda_function.py` y se ejecuta el deploy, se sube el código nuevo.
- [ ] En las pruebas en seco (con `docker` falso), los `.bat` y los `.sh` producen los mismos comandos en dev, staging y prod.

### R6 — Python 3.14 (O6)
- **R6.1** Provider `hashicorp/aws` en `~> 6.0`.
- **R6.2** `runtime = "python3.14"` y `compatible_runtimes = ["python3.14"]`.
- **R6.3** El layer es el zip descargado (cp314, Pillow 12.3.0, PyMuPDF 1.28.2), versionado en `external-resources/` y en reemplazo de `layer_thumbnail.zip` (D4).

**Aceptación**
- [ ] `terraform validate` OK.
- [ ] Al invocar `generateThumbnailsFromImage-dev` en Floci con una imagen real, se genera el thumbnail.

### R7 — Corrección de la policy
- **R7.1** `terraform-policy.json` cubre todas las funciones gestionadas (`SET-*-…` de D3).

### R8 — Lambda `SET-LE-PDF-FROM-IMAGE` (O7, D6)
- **R8.1** Lambda ZIP desde `generate-pdf-from-image/lambda_function.py`, runtime `python3.14`, con el layer de thumbnails (usa PIL).
- **R8.2** Sin trigger SQS: se invoca directamente con `{bucket_name, source_key, dest_key}`.
- **R8.3** Timeout 120 s y memoria 1024 MB (D12).

**Aceptación**
- [ ] Al invocarla en dev con una imagen del bucket, se genera el PDF en `dest_key`.
