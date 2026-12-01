# Requisitos — SDD-002

## 1. Contexto (hechos verificados)

### 1.1 SDS en `develop`

- AWS SDK for Java v2 `2.54.12` (`pom.xml`).
- Clientes AWS (paquete `config/aws`), **ninguno admite un endpoint propio**:

| Clase | Cliente | Uso |
|---|---|---|
| `AwsConfig` | `S3Client` (bean) | Subir y bajar archivos |
| `AwsConfig` | `S3Presigner` (bean, **nuevo desde el MR !716**) | URLs prefirmadas de descarga |
| `ThreadLocalLambdaClientProvider` | `LambdaClient` | Thumbnails, conversión a PDF, split |
| `ThreadLocalSqsClientProvider` | `SqsClient` (**nuevo desde el MR !716**) | Publicar en colas de thumbnails/conversión |
| `CloudWatchMetricsConfig` | CloudWatch | Métricas (deshabilitado por defecto: `AWS_METRICS_CLOUDWATCH_ENABLED=false`) |

- Credenciales: `AwsClientConfig.resolveCredentialsProvider` usa estáticas si `aws.use-static-credentials=true` (`AWS_STATIC_CREDENTIALS`, `aws.access-key`, `aws.secret-key`); si no, `DefaultCredentialsProvider`.
- SQS: si `AWS_SQS_*_ENABLED=false` (por defecto), `LambdaConversionStrategy` **invoca la Lambda directamente**; si es `true`, publica en la cola.
- Las URLs públicas de thumbnails y links se arman como `${aws.cloudfront.url}/<objectKey>` (`DocumentLinkCmd`, `DocumentDotLinkCmd`, `ThumbnailGenerateCmd`).
- Perfiles: existe `on-profile: local` (deshabilita Eureka, CORS). El README del SDS indica ejecutar con `-Dspring.profiles.active=local` y cargar un `.env` de `src/main/resources/env/` en la configuración de ejecución del IDE.
- Archivos `.env` versionados: `social-documents-dev.env`, `social-documents-local.env`. Existe en local, **sin versionar**, `social-documents-aws-local.env` con nombres de recursos viejos.
- Valores por defecto de nombres en `application.yml` (variable → default):

| Variable | Default en el SDS | Nombre en `local-aws` (dev) |
|---|---|---|
| `AWS_DOODLE_BUCKET` | `dh-set-dev-doodle` | `dh-set-dev-doodle` ✅ |
| `AWS_LAMBDA_GENERATE_THUMBNAIL_IMG` | `SET-Dev-generateThumbnailsFromImage` | `SET-LE-thumbnailsFromImage` |
| `AWS_LAMBDA_GENERATE_THUMBNAIL_PDF` | `SET-Dev-generateThumbnailsFromPdf` | `SET-LE-thumbnailsFromPdf` |
| `AWS_LAMBDA_CONVERT_MS_PDF` | `SET-LE-SS-MS-To-PDF` | `SET-LE-SS-MS-To-PDF` ✅ |
| `AWS_LAMBDA_CONVERT_HTML_PDF` | `SET-LE-SS-HTML-To-PDF` | `SET-LE-SS-HTML-To-PDF` ✅ |
| `AWS_LAMBDA_CONVERT_IMG_PDF` | `SET-LE-SS-IMAGE-To-PDF` | `SET-LE-PDF-FROM-IMAGE` ⚠️ |
| `AWS_LAMBDA_SPLIT_PDF_NAME` | `SET-LE-SplitPdfToImages` | `SET-LE-splitPdfToImages` ⚠️ (mayúscula) |

### 1.2 MR !716 (`config-aws-local` → `develop`, Draft, última actualización 2026-09-08)

| Cambio | Se reutiliza |
|---|---|
| `AwsProperties`: `aws.endpoint-local-url` | ✅ la idea (con otro nombre, ver D3) |
| `AwsConfig`: `S3Client` con `endpointOverride` + `forcePathStyle(true)` | ✅ |
| `ThreadLocalLambdaClientProvider`: `endpointOverride` | ✅ |
| Condición `useStaticCredentials && endpoint` | ❌ basta con que haya endpoint |
| `social-document-aws-local.env` | ✅ como base, **corrigiendo los nombres** a los de `local-aws` |
| ConversionMetadata, ReplaceSourceFile, DTOs, mappers, `Constants` | ❌ otra funcionalidad |
| `pom.xml`: `set-user-client` 0.3.2-RC1 → 0.4.0-RC1 | ❌ no relacionado |

No cubre `S3Presigner` ni `SqsClient`, que se agregaron a `develop` después.

### 1.3 `local-aws`

- Floci expone el puerto `4566` en el host → desde el SDS (que corre en Windows/IDE): `http://localhost:4566`.
- Credenciales de Floci: `test` / `test` (`.env.example`), región `us-east-1`.
- Recursos de dev: ver [../restructure/resources.md](../restructure/resources.md).
- Verificado en SDD-001: `SET-LE-PDF-FROM-IMAGE` invocada en Floci lee y escribe en `dh-set-dev-doodle`.

### 1.4 Estado del clone local del SDS

- `develop` local tiene 935 archivos modificados con 51 553 inserciones y 51 553 eliminaciones: aparentemente solo finales de línea. Hay que resolverlo antes de implementar para no mezclarlo (D5).

## 2. Alcance

**Incluye:** apuntar los clientes AWS del SDS a un endpoint configurable; `.env` de aws-local con los nombres de `local-aws`; documentación para levantarlo.

**No incluye:** cambios funcionales del MR !716 (metadata de conversión, replace source file); CloudWatch; cambios en `local-aws` (salvo lo que salga de D2); despliegues en AWS real.

## 3. Requisitos

| # | Requisito | Criterio de aceptación |
|---|---|---|
| R1 | Si `AWS_ENDPOINT_URL` está definido, **todos** los clientes usados (S3, S3Presigner, Lambda, SQS) apuntan a ese endpoint; S3 en *path-style* | Log al arrancar con el endpoint; subida a `dh-set-dev-doodle` en Floci visible con `aws s3 ls` |
| R2 | Sin `AWS_ENDPOINT_URL`, el comportamiento es idéntico al actual | Diff revisado: solo se agrega la rama condicional; dev/staging/prod no definen la variable |
| R3 | Archivo `social-documents-aws-local.env` con los nombres de recursos de `local-aws` | Cada `AWS_*` coincide con [resources.md](../restructure/resources.md) |
| R4 | No hace falta cuenta de AWS | Se levanta solo con `local-aws` + perfil `local` + el `.env` |
| R5 | Cambio mínimo, sin dependencias nuevas | Solo clases de `config/aws`, `application.yml` y el `.env` |
| R6 | Flujos de punta a punta funcionan contra Floci | Ver validación en [tasks.md](tasks.md) fase 3 |
| R7 | Documentado | README del SDS: cómo levantarlo con `local-aws` |
