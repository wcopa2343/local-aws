# Inventario de recursos — SDD-001 (D10)

Listado de **todos** los recursos que gestiona Terraform hoy, con su nombre actual y el propuesto.

**Convenciones**
- `{env}` = `dev` | `staging` | `prod` (variable `environment`).
- `{label}` = etiqueta de ambiente (variable `env_label`, D8): dev = `LE`, staging = `STAGING`, prod = `PROD`.
- `{label_lc}` = `{label}` en minúsculas (`le`, `staging`, `prod`). Se usa en ECR, que **exige minúsculas**.
- Estado: ✅ aprobado (D10 aprobado el 2026-11-17).

## 1. Lambda (6)

| Recurso TF actual → propuesto | Nombre actual | Nombre propuesto | Estado |
|---|---|---|---|
| `generate_thumbnails_from_image` → `generate_thumbnails_from_image` | `generateThumbnailsFromImage-{env}` | `SET-{label}-thumbnailsFromImage` | ✅ D3 |
| `generate_thumbnails_from_pdf` → `generate_thumbnails_from_pdf` | `generateThumbnailsFromPdf-{env}` | `SET-{label}-thumbnailsFromPdf` | ✅ D3 |
| `split_pdf_to_images` → `split_pdf_to_images` | `SET-{env}-splitPdfToImages` | `SET-{label}-splitPdfToImages` | ✅ D3 |
| `convert_msdoc_to_pdf` → `generate_pdf_from_ms` | `SET-{env}-Doodle-ConvertMsDocToPdf` | `SET-{label}-SS-MS-To-PDF` | ✅ D3 · ✅ D10 |
| `convert_html_to_pdf` → `generate_pdf_from_html` | `SET-{env}-Doodle-ConvertHtmlToPdf` | `SET-{label}-SS-HTML-To-PDF` | ✅ D3 · ✅ D10 |
| — → `generate_pdf_from_image` | — (nueva) | `SET-{label}-PDF-FROM-IMAGE` | ✅ D6 |

Se renombran los recursos TF internos para que coincidan con la carpeta del repo (en snake_case). Como `function_name` cambia de todas formas, las funciones se recrean igualmente; renombrar el recurso TF no añade impacto.

## 2. Lambda Layer (1)

| Recurso TF | Nombre actual | Nombre propuesto | Estado |
|---|---|---|---|
| `aws_lambda_layer_version.thumbnail` | `layer-thumbnail-{env}` | `SET-{label}-Doodle-pillow-pymupdf` | ✅ D10 |

Motivo: coincide con el nombre con el que Jenkins publica el layer (`SET-Doodle-pillow-pymupdf`, según el CHANGELOG del repo), con la etiqueta de ambiente añadida.

## 3. SQS (4)

| Recurso TF | Nombre actual | Nombre propuesto | Consumidor | Estado |
|---|---|---|---|---|
| `generate_thumbnails_from_image` | `doodle-{env}-generateThumbnailsFromImage` | `SET-{label}-thumbnailsFromImage-queue` | `SET-{label}-thumbnailsFromImage` | ✅ D10 |
| `generate_thumbnails_from_pdf` | `doodle-{env}-generateThumbnailsFromPdf` | `SET-{label}-thumbnailsFromPdf-queue` | `SET-{label}-thumbnailsFromPdf` | ✅ D10 |
| `html_conversion` | `pdf-converter-{env}-html-conversion-queue` | `SET-{label}-SS-HTML-To-PDF-queue` | `SET-{label}-SS-HTML-To-PDF` | ✅ D10 |
| `office_conversion` | `pdf-converter-{env}-office-conversion-queue` | `SET-{label}-SS-MS-To-PDF-queue` | `SET-{label}-SS-MS-To-PDF` | ✅ D10 |

✅ D10.1: no hay colas reales fuera de Terraform; las únicas colas son las que gestiona Terraform.

## 4. ECR (2)

| Recurso TF | Nombre actual | Nombre propuesto | Estado |
|---|---|---|---|
| `aws_ecr_repository.html_conversion` | `pdf-converter-{env}/document.conversion.html` | `set-{label_lc}-ss/html-to-pdf` | ✅ D10 |
| `aws_ecr_repository.office_conversion` | `pdf-converter-{env}/document.conversion.office` | `set-{label_lc}-ss/ms-to-pdf` | ✅ D10 |

Referencia: en AWS ya existen `set-le-ss/ms-to-pdf` y `set-le-ss/html-to-pdf`, y la propuesta sigue ese patrón.
✅ D10.2: **Terraform gestiona todos los repos ECR.**
- dev apunta a Floci, así que no hay conflicto: Terraform los crea.
- staging (`set-staging-ss/*`) y prod (`set-prod-ss/*`): Terraform los crea si no existen.
- Si en algún momento se aplica la etiqueta `LE` contra AWS real, donde `set-le-ss/*` ya existe, primero hay que **importarlos** con un bloque `import {}` y revisar el `plan`.
- ⚠️ `force_delete = true` en ECR: un repo importado y luego destruido por Terraform **pierde sus imágenes**. Por eso se usa `force_delete = var.target_env != "aws"` (solo en el emulador).

## 5. IAM (2)

| Recurso TF actual → propuesto | Nombre actual | Nombre propuesto | Estado |
|---|---|---|---|
| `aws_iam_role.dh_lambda` → `aws_iam_role.lambda` | `role-dh-lambda-{env}` | `SET-{label}-Doodle-lambda-role` | ✅ D10 |
| `aws_iam_role_policy.dh_lambda_policy` → `aws_iam_role_policy.lambda` | `policy-dh-lambda-{env}` | `SET-{label}-Doodle-lambda-policy` | ✅ D10 |

Se quita el "dh" de los nombres de recursos TF (R1) usando bloques `moved {}` para que Terraform no los recree solo por renombrar el recurso.

## 6. S3 (2)

| Recurso TF | Valor actual | Valor propuesto | Estado |
|---|---|---|---|
| `aws_s3_bucket.main` | `s3-demo-sds-dh-{env}` | `dh-set-{env}-doodle` | ✅ D5 |
| `aws_s3_bucket_lifecycle_configuration.main` | regla `delete-after-7-days`, todo el bucket, 7 días | regla `expire-after-2-days`, 2 días; filtro: dev/staging → todo el bucket, prod → prefijo `share/` | ✅ D11 |

Nota: en S3 los prefijos no llevan `/` inicial, así que `/share` se configura como `share/`.

## 7. Sin nombre propio (sin cambios)

| Recurso | Comentario |
|---|---|
| `aws_lambda_event_source_mapping` ×4 (`image_trigger`, `pdf_trigger`, `html_trigger`, `office_trigger`) | No tienen nombre; se recrean porque cambian la función o la cola |
| `data.archive_file.placeholder` | Pasa a generar `lambda_function.py` (handler nuevo) |
| Log groups `/aws/lambda/<función>` | Los crea Lambda automáticamente; los grupos con nombres antiguos quedan huérfanos |

## 8. Otros valores con nombre

| Dónde | Valor actual | Valor propuesto | Estado |
|---|---|---|---|
| `common_tags.Project` (`main.tf`) | `dh` | `doodle` | ✅ D10 |
| Imagen Docker local (scripts) | `document-conversion-office`, `document-conversion-html` | `generate-pdf-from-ms`, `generate-pdf-from-html` (nombre de la carpeta del repo) | ✅ D10 |
| `terraform-policy.json` (Lambda) | `generateThumbnails*`, `SET-*-Doodle-*`, `layer-thumbnail-*` | `SET-*` (funciones y layers) | ✅ D10 |
| `terraform-policy.json` (S3) | `s3-demo-sds-dh-*` | `dh-set-*-doodle` | ✅ |
| `terraform-policy.json` (SQS) | `doodle-*`, `pdf-converter-*` | `SET-*` | ✅ D10 |
| `terraform-policy.json` (IAM) | `role-dh-lambda-*` | `SET-*-Doodle-lambda-*` | ✅ D10 |
| `terraform-policy.json` (ECR) | `repository/pdf-converter-*` | `repository/set-*-ss/*` | ✅ D10 |
