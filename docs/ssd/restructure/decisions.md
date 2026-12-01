# Decisiones — SDD-001

Estados: ⏳ pendiente · ✅ resuelta

## Resueltas (2026-11-17)

| # | Decisión | Resolución |
|---|---|---|
| D1 | Estructura de carpetas | ✅ **Opción A**: una carpeta por proyecto, `projects/doodle/` |
| D2 | Ubicación del clone | ✅ Clone en `projects/doodle/lambdas`. La carpeta actual `lambdas-code-dh/` se renombra a `lambdas-code-dh.bak` (no se borra) |
| D3 | Nombres de las funciones Lambda | ✅ **Se cambian** (tabla abajo). `LE` = *lower env* (dev, qa) |
| D4 | Origen del layer Python 3.14 | ✅ **Opción a**: zip descargado `SET-Doodle-pillow-pymupdf-…zip`, versionado en `external-resources/` |
| D5 | Bucket S3 | ✅ El bucket real existe pero **no** lo gestiona Terraform. Se crea uno **nuevo** `dh-set-{env}-doodle`, gestionado por Terraform, con un ciclo de vida que **elimina los objetos a los 2 días** |
| D6 | Lambda `generate-pdf-from-image` | ✅ **Se crea**, con el nombre `SET-LE-PDF-FROM-IMAGE` |
| D7 | Alcance del setup | ✅ Solo prepara el entorno (`all.sh` levanta y despliega) |

### Mapeo de nombres (D3)

| Carpeta en el repo | Función Lambda (lower env) | Tipo | Trigger |
|---|---|---|---|
| `generate-pdf-from-html` | `SET-LE-SS-HTML-To-PDF` | Docker | SQS `html_conversion` |
| `generate-pdf-from-image` | `SET-LE-PDF-FROM-IMAGE` | ZIP | Invocación directa (nueva) |
| `generate-pdf-from-ms` | `SET-LE-SS-MS-To-PDF` | Docker | SQS `office_conversion` |
| `generate-thumbnails-from-image` | `SET-LE-thumbnailsFromImage` | ZIP | SQS `generate_thumbnails_from_image` |
| `generate-thumbnails-from-pdf` | `SET-LE-thumbnailsFromPdf` | ZIP | SQS `generate_thumbnails_from_pdf` |
| `split-pdf-to-images` | `SET-LE-splitPdfToImages` | ZIP | Ninguno (igual que hoy) |

### Resueltas (2026-11-17, segunda ronda)

| # | Decisión | Resolución |
|---|---|---|
| D8 | Etiqueta por ambiente | ✅ Variable `env_label` en cada tfvars: **dev = `LE`**, **staging = `STAGING`**, **prod = `PROD`** |
| D9 | Ambiente `qa` | ✅ **No se agrega** por ahora (se mantienen dev, staging y prod) |
| D11 | Alcance de la expiración a 2 días | ✅ **dev y staging: todo el bucket** · **prod: solo el prefijo `share/`** |
| D12 | Recursos de `SET-{label}-PDF-FROM-IMAGE` | ✅ Igual que split-pdf: **120 s / 1024 MB**, con el layer de thumbnails |

### Resueltas (2026-11-17, tercera ronda)

| # | Decisión | Resolución |
|---|---|---|
| D10 | Inventario de nombres | ✅ **Aprobado** tal como está en [resources.md](resources.md) |
| D10.1 | Colas SQS | ✅ Solo existen las colas de este Terraform; no hay productores con nombres heredados |
| D10.2 | ECR | ✅ **Terraform gestiona todos los repos.** Si se aplica `LE` en AWS real, se importan los `set-le-ss/*` existentes. `force_delete` solo en el emulador |

| D13 | ¿Variable `LAMBDAS_DIR` para usar un clone externo (ej. `DOODLE/BE/aws-lambda`)? | ✅ **No.** El código vive siempre en `projects/<proyecto>/lambdas` (ruta fija, sin configuración). Esa carpeta es el clone de trabajo: allí se cambia de rama, se hacen commits y push. El clone externo deja de usarse |

**No quedan decisiones pendientes.**

## Notas

- **D3:** cambiar `function_name` en Terraform destruye y vuelve a crear la función. En Floci (dev) no tiene impacto. Si este Terraform ya se aplicó en staging o prod, el `plan` mostrará los reemplazos.
- **D3 + LE:** como `qa` no se agrega (D9), por ahora no hay choque de nombres. Si en el futuro se agrega `qa` con `LE`, no podrá convivir con dev en la misma cuenta.
- **D5:** el bucket anterior `s3-demo-sds-dh-{env}` sí lo creó este Terraform (al menos en dev/Floci). Al cambiar el nombre se destruye, y como tiene `force_destroy = true`, se borra su contenido. Que el bucket real no esté gestionado por Terraform significa que no se toca.
- **D4:** el zip pesa 34 MB y reemplaza a `layer_thumbnail.zip` (32 MB, cp310). El repo crece unos 34 MB.
- **D6:** según su código, la Lambda recibe `{bucket_name, source_key, dest_key}` directamente; no usa SQS.
