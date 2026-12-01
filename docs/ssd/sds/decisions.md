# Decisiones — SDD-002

Estados: ⏳ pendiente · ✅ resuelta

| # | Decisión | Opciones | Estado |
|---|---|---|---|
| D1 | ¿Dónde se implementa? | **A (recomendada):** rama nueva desde `develop` (ej. `feature/aws-local-floci`) y cerrar el MR !716 · **B:** actualizar el MR !716 (rebase sobre `develop` y revertir lo que no aplica) | ⏳ |
| D2 | Nombres de pdf-from-image y split | En el `.env` se usan los de `local-aws` (`SET-LE-PDF-FROM-IMAGE`, `SET-LE-splitPdfToImages`). Pendiente: ¿el nombre real en AWS es el default del SDS (`SET-LE-SS-IMAGE-To-PDF`, `SET-LE-SplitPdfToImages`)? Si es así, ¿se renombra en `local-aws` (Terraform + `project.env`) para que coincida? | ⏳ |
| D3 | Dónde se define `aws.endpoint-url` en `application.yml` | **A (recomendada):** solo en el perfil `local` · **B:** en el bloque `aws:` común con default vacío | ⏳ |
| D4 | Archivo `.env` | ✅ Se versiona `env/social-documents-aws-local.env` (nombre consistente con los otros `.env`), con la sección AWS corregida a los nombres de `local-aws` | ✅ |
| D5 | 935 archivos con cambios de fin de línea en el `develop` local del SDS | Revisarlos y descartarlos (o commitearlos) antes de crear la rama. Lo decide el usuario; no se tocan sin aprobación | ⏳ |
| D6 | SQS en local | **A (recomendada):** deshabilitado (invocación directa de Lambdas), y probar SQS → Lambda en Floci como paso opcional · **B:** habilitado desde el inicio | ⏳ |
| D7 | Credenciales de otros servicios en el `.env` (Redis, PI, etc.) | ✅ Se dejan como están: son de ambientes menores | ✅ |

## Notas

- **D1:** el MR !716 mezcla la integración con Floci con otra funcionalidad (metadata de conversión, replace source file) y un cambio de versión en el `pom.xml`. Rehacerlo desde `develop` deja un MR chico y fácil de revisar.
- **D2:** para el uso local da igual (el `.env` manda), pero si los nombres de `local-aws` no coinciden con los de AWS real, el `.env` de dev/staging y el de aws-local divergen.
- **D3:** el SDK 2.54 también lee la variable de entorno `AWS_ENDPOINT_URL` por su cuenta. Como solo el `.env` de aws-local la define, no afecta a otros ambientes.
