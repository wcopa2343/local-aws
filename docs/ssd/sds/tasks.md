# Tareas — SDD-002

> Todo en el repo `social-documents`, salvo que se indique. Un commit por fase.

## Fase 0 — Preparación
- [ ] Resolver D5 (finales de línea en el `develop` local)
- [ ] Crear la rama según D1
- [ ] `local-aws` levantado en dev: `all.sh dev`; `aws lambda list-functions` muestra las 6 funciones
- **Validación:** `git status` limpio en la rama nueva

## Fase 1 — Endpoint configurable (R1, R2, R5)
- [ ] `AwsProperties`: `endpointUrl`
- [ ] `AwsClientConfig`: `hasCustomEndpoint` + `applyEndpoint`
- [ ] `AwsConfig`: `S3Client` (path-style) y `S3Presigner`
- [ ] `ThreadLocalLambdaClientProvider` y `ThreadLocalSqsClientProvider`
- [ ] `application.yml`: `aws.endpoint-url` según D3
- **Validación:** `mvn -pl documents-service -am compile` y tests existentes; sin `AWS_ENDPOINT_URL` no aparece el log de override

## Fase 2 — `.env` de aws-local (R3, R4)
- [ ] `env/social-documents-aws-local.env` con la sección AWS de [design.md §3](design.md)
- [ ] Verificar `SDS_STORAGE` (`s3` vs `S3`) y las URLs de las colas (`aws sqs get-queue-url`)
- **Validación:** el SDS arranca con perfil `local` + este `.env`; log `AWS endpoint override: http://localhost:4566`

## Fase 3 — Pruebas de punta a punta contra Floci (R6)
- [ ] Subir una imagen → objeto en `dh-set-dev-doodle` + thumbnail (`SET-LE-thumbnailsFromImage`)
- [ ] Subir un PDF → thumbnail (`SET-LE-thumbnailsFromPdf`) y split (`SET-LE-splitPdfToImages`)
- [ ] Subir un documento Office → PDF (`SET-LE-SS-MS-To-PDF`)
- [ ] HTML/mensaje → PDF (`SET-LE-SS-HTML-To-PDF`)
- [ ] Imagen → PDF (`SET-LE-PDF-FROM-IMAGE`)
- [ ] Descarga con URL prefirmada (`S3Presigner`)
- [ ] URL de thumbnail (`AWS_DOODLE_CLOUDFRONT`) abre en el navegador
- [ ] Opcional (D6): habilitar un `AWS_SQS_*_ENABLED=true` y comprobar que la cola dispara la Lambda
- **Validación:** cada flujo con su resultado (OK / falla + causa) anotado aquí; los payloads que no coincidan con `aws-lambda` se registran como hallazgo

## Fase 4 — Documentación (R7)
- [ ] README del SDS: sección "Run with local-aws (Floci)" ([design.md §4](design.md))
- [ ] CHANGELOG del SDS
- [ ] En `local-aws`: enlace a este SDD desde el README
- [ ] Cerrar el MR !716 (si D1 = A) con un comentario que apunte al MR nuevo

## Cierre
- [ ] Marcar el SDD como ✅ Implementado en [README.md](README.md)
