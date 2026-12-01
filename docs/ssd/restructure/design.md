# Diseño — SDD-001

> Las secciones marcadas con **(Dn)** dependen de una decisión pendiente de [decisions.md](decisions.md).

## 1. Estructura de carpetas (R1) — (D1)

### Opción A — una carpeta por proyecto (recomendada)

```
local-aws/
├── docker-compose.yml            ← común: Floci, Terraform, AWS CLI
├── .env.example                  ← + PROJECT=doodle
├── .gitattributes
├── setup.sh / setup.bat          ← setup inicial (R2)
├── scripts/                      ← lógica común a todos los proyectos
│   ├── linux/common.sh
│   └── windows/common.bat
├── docs/
│   ├── COMANDOS_BASICOS.md
│   └── ssd/restructure/          ← este SDD
└── projects/
    └── doodle/
        ├── project.env           ← URL/rama del repo y mapeo de lambdas (R3.2)
        ├── infrastructure/       ← antes infrastructure-dh/
        │   ├── environments/{dev,staging,prod}/terraform.tfvars
        │   ├── modules/
        │   ├── external-resources/   ← terraform-policy.json (+ layer si D4 = a)
        │   ├── main.tf, providers.tf, variables.tf, outputs.tf
        ├── lambdas/              ← clone de aws-lambda (ignorado por git)
        ├── .build/               ← zips generados (ignorado por git)
        └── scripts/
            ├── linux/            ← antes deploy-dh-sh/
            └── windows/          ← antes deploy-dh/
```

### Opción B — agrupar por tipo

```
infrastructure/doodle/   lambdas/doodle/   scripts/doodle/
```
Es igual de válida, pero cada proyecto queda repartido en tres sitios.

### Movimientos (opción A)

| Antes | Después |
|---|---|
| `infrastructure-dh/` | `projects/doodle/infrastructure/` |
| `infrastructure-dh/externalResource/` | `projects/doodle/infrastructure/external-resources/` |
| `deploy-dh/` | `projects/doodle/scripts/windows/` |
| `deploy-dh-sh/` | `projects/doodle/scripts/linux/` |
| `deploy-dh*/common.*` | `scripts/{linux,windows}/common.*` |
| `lambdas-code-dh/` (no versionada) | `projects/doodle/lambdas/` (clone) — (D2) |
| `COMANDOS_BASICOS.md` | `docs/COMANDOS_BASICOS.md` |

## 2. docker-compose (R1)

- `terraform` y `aws-cli` montan `./projects:/projects`.
- `terraform` selecciona el proyecto con `-chdir`:
  ```bash
  docker compose exec terraform terraform -chdir=/projects/${PROJECT}/infrastructure init
  docker compose exec terraform terraform -chdir=/projects/${PROJECT}/infrastructure apply \
    -var-file=environments/dev/terraform.tfvars
  ```
- `PROJECT` se define en `.env` (por defecto `doodle`), y los scripts también aceptan `PROJECT` como variable.
- Las rutas de `--zip-file fileb://` pasan a ser `/projects/doodle/.build/<lambda>.zip`.

## 3. `project.env` (R3.2) y `env_label` (R3.4)

Cada `environments/<env>/terraform.tfvars` añade:

| Variable | dev | staging | prod |
|---|---|---|---|
| `env_label` | `LE` | `STAGING` | `PROD` |
| `lifecycle_prefix` | `""` (todo) | `""` (todo) | `"share/"` |

Con `env_label`,  Terraform construye los nombres como `SET-${var.env_label}-…`, y `common.sh`/`common.bat` leen `env_label` igual que hoy leen `target_env`.

Archivo de configuración del proyecto, en formato `CLAVE=valor` para que sh y bat puedan leerlo:

```ini
LAMBDAS_REPO_URL=https://git.digitalharbor.us/set/doodle/aws-lambda.git
LAMBDAS_REPO_BRANCH=main

# Lambdas ZIP: carpeta_repo:nombre_funcion  ({label} se reemplaza por env_label del tfvars)
ZIP_LAMBDAS=generate-thumbnails-from-image:SET-{label}-thumbnailsFromImage generate-thumbnails-from-pdf:SET-{label}-thumbnailsFromPdf split-pdf-to-images:SET-{label}-splitPdfToImages generate-pdf-from-image:SET-{label}-PDF-FROM-IMAGE

# Lambdas Docker: carpeta_repo:imagen_local:sufijo_repo_ecr:nombre_funcion
DOCKER_LAMBDAS=generate-pdf-from-ms:document-conversion-office:document.conversion.office:SET-{label}-SS-MS-To-PDF generate-pdf-from-html:document-conversion-html:document.conversion.html:SET-{label}-SS-HTML-To-PDF
```

Los nombres de las funciones siguen la tabla de D3. Los repos ECR mantienen su nombre actual mientras D10 siga pendiente.

## 4. Setup inicial (R2)

```
setup.sh [proyecto]   (por defecto: doodle)
 1. check: docker, docker compose, git           → error claro si falta
 2. .env  : copiar .env.example si no existe
 3. lambdas:
      no existe          → git clone -b $BRANCH $URL projects/<p>/lambdas
      existe y es git    → git -C ... pull --ff-only
      existe y no es git → ERROR, no tocar nada
 4. (layer: no aplica, D4 = a — viene versionado)
 5. imprimir siguientes pasos
```

- Puede ejecutarse varias veces sin efectos no deseados.
- La autenticación del clone la maneja el git del usuario (credential helper por HTTPS, o SSH cambiando la URL en `project.env`).
- `setup.bat` hace lo mismo.

## 5. Layer (R6.3) — ✅ D4 = a

**Decisión:** copiar el zip descargado a `projects/doodle/infrastructure/external-resources/layer_thumbnail.zip` (reemplaza al de cp310) y versionarlo. `layer.tf` no cambia de ruta, solo `compatible_runtimes`. El setup **no** genera el layer.

Opciones evaluadas:

| Opción | Cómo | Pros | Contras |
|---|---|---|---|
| a | Copiar el zip descargado a `external-resources/layer_thumbnail.zip` y versionarlo | Simple; no requiere build | 34 MB en git; puede desfasarse del repo |
| **b** | El setup ejecuta el build de `layers/generate-thumbnails` del repo → `lambdas/layers/generate-thumbnails/python-layer.zip`; Terraform lo lee desde ahí | Reproducible; siempre coincide con el repo; no se versiona aquí | El setup tarda más (build Docker) |
| c | b + fallback a a | Robusto | Dos fuentes de verdad |


## 6. Build y deploy (R5)

### ZIP
```
para cada carpeta:funcion en ZIP_LAMBDAS:
  rm -f .build/<carpeta>.zip
  zip -j .build/<carpeta>.zip lambdas/<carpeta>/lambda_function.py   (bat: Compress-Archive -Force)
  aws lambda update-function-code --function-name <funcion> --zip-file fileb:///projects/<p>/.build/<carpeta>.zip
```
- Las dependencias (PIL y pymupdf) vienen del layer; `boto3` lo incluye el runtime.

### Docker
- `docker build --platform linux/amd64 --provenance=false lambdas/<carpeta>`.
- La lógica de ambiente (Floci: etiqueta local / AWS: login, push a ECR y URI de ECR) no cambia.

### Scripts por proyecto
`projects/doodle/scripts/{linux,windows}/`: `deploy-menu`, `deploy`, `deploy-python-lambdas`, `deploy-docker-lambdas` y `all` (solo sh). Todos cargan `scripts/*/common.*` y `project.env`.

## 7. Terraform (R4, R5.3, R6, R7)

| Archivo | Cambio |
|---|---|
| `providers.tf` | `version = "~> 6.0"` |
| `modules/compute/lambdas_python.tf` | `handler = "lambda_function.lambda_handler"`, `runtime = "python3.14"`; placeholder con `filename = "lambda_function.py"` |
| `modules/compute/layer.tf` | `compatible_runtimes = ["python3.14"]` (misma ruta; zip reemplazado) |
| `modules/storage/s3.tf` | `bucket = "dh-set-${var.environment}-doodle"`; regla `expire-after-2-days` con `filter { prefix = var.lifecycle_prefix }` |
| `variables.tf` + `environments/*/terraform.tfvars` | Variables nuevas `env_label` y `lifecycle_prefix` (ver §3) |
| Todos los módulos | Nombres según [resources.md](resources.md) (D10); bloques `moved {}` para los recursos TF renombrados |
| `modules/registry/ecr.tf` | `force_delete = var.target_env != "aws"` (D10.2) |
| `modules/compute/lambdas_*.tf` | `function_name` según D3: `SET-${var.env_label}-…` |
| `external-resources/terraform-policy.json` | patrón S3 `dh-set-*-doodle`; Lambda `SET-*` |
| `modules/compute/lambdas_python.tf` + `outputs.tf` | Nueva Lambda `SET-${var.env_label}-PDF-FROM-IMAGE`: 120 s / 1024 MB, con layer, sin SQS |

Al migrar al provider 6.x hace falta `terraform init -upgrade`. Antes de cualquier `apply` hay que revisar el `plan`, porque es un cambio de versión mayor.

## 8. Riesgos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| Provider 5 → 6 con cambios incompatibles | `plan` con cambios inesperados | Revisar `plan` en dev antes de staging/prod |
| Floci no soporta `python3.14` | dev bloqueado | Probar en la fase 4; si falla, documentarlo y evaluar el emulador nuevo |
| Cambio de nombre del bucket de este TF (`s3-demo-sds-dh-*`, `force_destroy = true`) | Se borra ese bucket y su contenido | Es el bucket de pruebas de este TF; el bucket real no se toca (D5). Revisar `plan` |
| Cambio de `function_name` (D3) | Las funciones se recrean | En dev no tiene impacto; revisar `plan` en staging/prod |
| ECR `set-le-ss/*` ya existe en AWS | El `apply` con `LE` contra AWS real falla por conflicto | D10.2: bloque `import {}` antes del `apply`; `force_delete` solo en el emulador |
| Clone HTTPS sin credenciales | El setup pide usuario/token | Documentar el credential helper o SSH |
| `lambdas-code-dh` local con cambios no subidos | Se perderían | Renombrar a `.bak` en vez de borrar (D2) |
