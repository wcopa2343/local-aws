# Tareas — SDD-001

> Un commit por fase. No se empieza una fase sin haber validado la anterior.
> SDD 🟢 aprobado: todas las decisiones están resueltas y se pueden hacer todas las fases.

## Fase 1 — Nueva estructura (R1)
- [x] `git mv` de `infrastructure-dh/`, `deploy-dh/` y `deploy-dh-sh/` según [design.md §1](design.md)
- [x] Mover `common.sh` / `common.bat` a `scripts/{linux,windows}/`
- [x] Mover `COMANDOS_BASICOS.md` a `docs/`
- [x] `docker-compose.yml`: montar `./projects`, usar `PROJECT`
- [x] Ajustar rutas en scripts, `.gitignore` y `.env.example` (+ `PROJECT=doodle`)
- [x] README: estructura nueva
- **Validación:** `docker compose config -q`, `terraform validate`, pruebas en seco de los scripts, `git log --follow`

## Fase 2 — Setup inicial (R2)
- [x] `projects/doodle/project.env`
- [x] `setup.sh` y `setup.bat`
- [x] `.gitignore`: `projects/*/lambdas/`, `projects/*/.build/`, `*.bak/`
- [x] Renombrar `lambdas-code-dh/` → `lambdas-code-dh.bak` (D2)
- [x] README: sección Setup
- **Validación:** ejecutar el setup 2 veces; probarlo con una carpeta que no es un repo git; comprobar que no sobrescribe `.env`

## Fase 3 — Build y deploy con el repo (R3, R5)
- [x] Scripts leen `ZIP_LAMBDAS` / `DOCKER_LAMBDAS` de `project.env`
- [x] Generar el ZIP siempre desde `lambda_function.py` en `.build/`
- [x] Docker: contexto de build = carpeta del repo
- **Validación:** pruebas en seco de `.sh` y `.bat` en dev, staging y prod con `docker` falso, comparando la salida de ambos

## Fase 4 — Python 3.14 (R5.3, R6)
- [x] `providers.tf` → `~> 6.0`
- [x] Handler `lambda_function.lambda_handler`, runtime `python3.14`
- [x] Copiar el layer descargado a `external-resources/layer_thumbnail.zip` (D4-a) y `compatible_runtimes = ["python3.14"]`
- **Validación:** `terraform init -upgrade`, `validate` y `plan` en dev (revisar el plan); `apply` en Floci; invocar `generateThumbnailsFromImage-dev` con una imagen real

## Fase 5 — Nombres oficiales + bucket S3 (R3.3–R3.5, R4, R7)
- [x] Variables `env_label` y `lifecycle_prefix` en `variables.tf` y en cada tfvars
- [x] Nombres según [resources.md](resources.md) en todos los módulos + bloques `moved {}`
- [x] ECR: `force_delete = var.target_env != "aws"` (D10.2)
- [x] `project.env`: mapeo con `{label}`; `common.*` leen `env_label`
- [x] `s3.tf` → `dh-set-${var.environment}-doodle` + regla de 2 días con `filter { prefix = var.lifecycle_prefix }`
- [x] `terraform-policy.json`: patrones nuevos (Lambda, layer, S3, SQS, ECR, IAM)
- [x] `docs/COMANDOS_BASICOS.md`: nombre del bucket
- **Validación:** `plan` en dev (bucket nuevo, 2 días sin prefijo) y `plan` en prod (prefijo `share/`, sin `apply`); no queda ninguna referencia a `s3-demo-sds-dh`, `role-dh-` ni `layer-thumbnail-` (búsqueda con `grep`)

## Fase 6 — Lambda `SET-{label}-PDF-FROM-IMAGE` (R8)
- [x] Recurso en `modules/compute/lambdas_python.tf` (120 s / 1024 MB, con layer, sin SQS) + output
- [x] Ya incluida en `ZIP_LAMBDAS` (fase 5)
- **Validación:** `plan`/`apply` en dev; invocar con `{bucket_name, source_key, dest_key}`

## Pendiente — `all.sh` por modos (agregado 2026-11-17)
Objetivo: que al ejecutar `all.sh` de nuevo se use siempre el código más reciente, y poder elegir qué se actualiza.

| Comando | Qué hace |
|---|---|
| `all.sh [env]` | Todo: actualizar el repo de lambdas + `terraform apply` + generar zips/imágenes + deploy |
| `all.sh infra [env]` | Cambios de infraestructura: `terraform apply` + deploy del código (las Lambdas recreadas quedan con el placeholder hasta que se despliega el código) |
| `all.sh code [env]` | Solo código: actualizar el repo + generar zips/imágenes de nuevo + deploy, **sin** `terraform apply` |

- [ ] Actualizar el repo de lambdas con `git pull --ff-only`, sin borrar ni clonar de nuevo: así no se pierden cambios locales. Si hay cambios sin commitear o la rama se desvió, avisar y seguir con el código local.
- [ ] Generar siempre los zips y las imágenes (ya cubierto por la fase 3).
- [ ] Equivalente en Windows: `all.bat` (hoy no existe).
- [ ] Documentar los modos en el README.
- **Validación:** prueba en seco de los 3 modos; con cambios locales en el repo, `code` no los pisa.

## Cierre
- [x] Actualizar la sección Pendientes del README (quitar Python 3.14 y la reestructura de Python)
- [x] Marcar el SDD como ✅ Implementado en [README.md](README.md)

## Notas de implementación (2026-11-17)

- **Floci 2.5.0** (fijado en el commit anterior) no trae `curl` y guarda su estado en `/app/data`. Se corrigió `docker-compose.yml`: healthcheck con `/usr/local/bin/healthcheck.sh` y volumen `floci-data:/app/data`. Con el healthcheck anterior, el contenedor `terraform` nunca arrancaba.
- **Validación en Floci (dev):** `terraform plan`/`apply` crearon 21 recursos. `SET-LE-PDF-FROM-IMAGE` (python3.14 + layer) se invocó con una imagen real y generó el PDF en `dh-set-dev-doodle`. La regla de ciclo de vida aplicada es `Expiration.Days = 2` con `Prefix = ""`.
- **No validado en real:** el build de las imágenes Docker (`generate-pdf-from-ms`, `generate-pdf-from-html`) y el `plan` de staging/prod (requieren credenciales AWS). Los scripts sí se probaron en seco en los 3 ambientes (`.sh` y `.bat`).
- **Pruebas de `.bat`:** ejecutar `cmd.exe` directamente desde WSL cuelga los `for /f` y las tuberías dentro de los loops (problema de interop de WSL). Lanzados desde PowerShell, como los ejecuta un usuario de Windows, funcionan bien.
- **Clone y credenciales:** el git de WSL no tenía credenciales HTTPS para GitLab; el de Windows sí (Credential Manager). El clone inicial se hizo con el git de Windows y se configuró `core.autocrlf=true` en ese clone para que WSL y Windows vean el mismo estado. El README documenta cómo usar el Credential Manager de Windows desde WSL.
- Se eliminaron las variables sin uso `aws_region` (en `compute` y `security`), `sqs_urls` y `ecr_urls` (en `compute`).
- Las Lambdas ZIP empaquetan todos los `*.py` de su carpeta (hoy solo `lambda_function.py`), para admitir módulos adicionales en el futuro.
