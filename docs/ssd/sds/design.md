# Diseño — SDD-002

Rutas relativas a `documents-service/src/main/` del repo `social-documents`.

## 1. Endpoint configurable (Java)

### 1.1 `AwsProperties`

```java
@Value("${aws.endpoint-url:}")
private String endpointUrl;
```

### 1.2 `AwsClientConfig` — un solo punto de decisión

```java
public boolean hasCustomEndpoint(AwsProperties p) {
    return StringUtils.hasText(p.getEndpointUrl());
}

public <B extends SdkClientBuilder<B, ?>> B applyEndpoint(B builder, AwsProperties p) {
    if (hasCustomEndpoint(p)) {
        builder.endpointOverride(URI.create(p.getEndpointUrl()));
    }
    return builder;
}
```

La condición es **solo** "hay endpoint" (el MR !716 además exigía `useStaticCredentials`, que no aporta nada).

### 1.3 Clientes

| Clase | Cambio |
|---|---|
| `AwsConfig.getS3Client()` | `applyEndpoint(builder, p)` y, si hay endpoint, `.forcePathStyle(true)` |
| `AwsConfig.s3Presigner()` | Si hay endpoint: `.endpointOverride(uri)` + `.serviceConfiguration(S3Configuration.builder().pathStyleAccessEnabled(true).build())` (`S3Presigner.Builder` no es un `SdkClientBuilder`) |
| `ThreadLocalLambdaClientProvider.init()` | `applyEndpoint(builder, p)` |
| `ThreadLocalSqsClientProvider.init()` | `applyEndpoint(builder, p)` |
| `CloudWatchMetricsConfig` | Sin cambios (deshabilitado en local) |

Un `log.info("AWS endpoint override: {}", url)` al crear el `S3Client` (una vez; los clientes `ThreadLocal` se crean por hilo y llenarían el log).

**Por qué hace falta `forcePathStyle`:** sin él, el SDK arma URLs `http://dh-set-dev-doodle.localhost:4566/...`, que Java no resuelve. El SDK 2.54 lee `AWS_ENDPOINT_URL` por sí solo, pero no activa *path-style*, así que el cambio en Java es necesario.

## 2. `application.yml`

Según D3:

- **Opción A (recomendada):** solo dentro del bloque `on-profile: local`:
  ```yaml
  aws:
    endpoint-url: ${AWS_ENDPOINT_URL:}
  ```
  Fuera del perfil `local` la propiedad no existe → `@Value` toma `""` → no hay override, aunque alguien defina la variable.
- **Opción B:** en el bloque `aws:` común con default vacío (como el MR !716).

## 3. `.env` de aws-local

Archivo `env/social-documents-aws-local.env`, versionado (D4). Se parte del archivo actual (Mongo, Kafka, Redis, PI, etc. **se dejan como están**) y solo se corrige la sección AWS:

```properties
# AWS — local-aws (Floci). Requires local-aws running: docker compose --profile floci up -d
AWS_ENDPOINT_URL=http://localhost:4566
AWS_STATIC_CREDENTIALS=true
AWS_ACCESS_KEY=test
AWS_SECRET_KEY=test
AWS_REGION=us-east-1

SDS_STORAGE=s3
SDS_CONVERSION=lambda_source

AWS_DOODLE_BUCKET=dh-set-dev-doodle
AWS_DOODLE_CLOUDFRONT=http://localhost:4566/dh-set-dev-doodle

AWS_LAMBDA_GENERATE_THUMBNAIL_IMG=SET-LE-thumbnailsFromImage
AWS_LAMBDA_GENERATE_THUMBNAIL_PDF=SET-LE-thumbnailsFromPdf
AWS_LAMBDA_CONVERT_MS_PDF=SET-LE-SS-MS-To-PDF
AWS_LAMBDA_CONVERT_HTML_PDF=SET-LE-SS-HTML-To-PDF
AWS_LAMBDA_CONVERT_IMG_PDF=SET-LE-PDF-FROM-IMAGE
AWS_LAMBDA_SPLIT_PDF_NAME=SET-LE-splitPdfToImages

# SQS disabled: Lambdas are invoked directly (see D6)
AWS_SQS_THUMBNAIL_IMG_ENABLED=false
AWS_SQS_THUMBNAIL_PDF_ENABLED=false
AWS_SQS_OFFICE_PDF_ENABLED=false
AWS_SQS_HTML_PDF_ENABLED=false
AWS_SQS_THUMBNAIL_IMG_URL=http://localhost:4566/000000000000/SET-LE-thumbnailsFromImage-queue
AWS_SQS_THUMBNAIL_PDF_URL=http://localhost:4566/000000000000/SET-LE-thumbnailsFromPdf-queue
AWS_SQS_OFFICE_PDF_URL=http://localhost:4566/000000000000/SET-LE-SS-MS-To-PDF-queue
AWS_SQS_HTML_PDF_URL=http://localhost:4566/000000000000/SET-LE-SS-HTML-To-PDF-queue

AWS_METRICS_CLOUDWATCH_ENABLED=false
```

Valores **por verificar** en la fase 3:
- `SDS_STORAGE`: el MR usaba `S3`, el default es `s3`; revisar si `StorageHandlerService` compara sin distinguir mayúsculas.
- URL de las colas: la cuenta `000000000000` sale de `docs/COMANDOS_BASICOS.md`; confirmar con `aws sqs get-queue-url`.
- `AWS_DOODLE_CLOUDFRONT`: que Floci sirva `GET http://localhost:4566/<bucket>/<key>` sin firma (lo usa el navegador para ver thumbnails).
- Nombres de pdf-from-image y split (D2).

## 4. Cómo se levanta (para el README del SDS)

1. En `local-aws`: `./setup.sh` y `./projects/doodle/scripts/linux/all.sh dev` (o los pasos de Windows).
2. En el IDE: perfil `local` (`-Dspring.profiles.active=local`) y archivo de variables `env/social-documents-aws-local.env`.
3. Arrancar el SDS; en el log debe aparecer `AWS endpoint override: http://localhost:4566`.

## 5. Riesgos

| Riesgo | Mitigación |
|---|---|
| Que el override se active fuera de local | Opción A de D3: la propiedad solo existe en el perfil `local` |
| El payload que envía el SDS no coincide con el código actual de `aws-lambda` | Se valida en la fase 3, Lambda por Lambda |
| Floci no soporta algo (presigned, GET anónimo, SQS → Lambda) | Se documenta como limitación local; SQS queda deshabilitado por defecto |
| Ruido de finales de línea en el clone local | D5: resolver antes de crear la rama |
