# Floci AWS Dev Environment

Entorno local de desarrollo AWS usando [Floci](https://floci.io/aws/), Terraform y AWS CLI orquestados con Docker Compose.

## Versiones

| Componente | Imagen |
|---|---|
| Floci (emulador AWS) | `floci/floci:2.5.0` |
| Terraform | `hashicorp/terraform:1.17.2` |
| AWS CLI | `amazon/aws-cli:2.40.4` |
| Provider AWS de Terraform | `hashicorp/aws ~> 5.0` |

Las versiones están fijadas en `docker-compose.yml` para que todos usen el mismo entorno. Para actualizar, cambia el tag ahí.

## Cómo funciona

Cada ambiente tiene su archivo `infrastructure-dh/environments/<env>/terraform.tfvars`. Dos variables controlan el comportamiento:

| Variable | Para qué sirve | Valores |
|---|---|---|
| `environment` | Nombre del ambiente; se usa en los nombres de recursos (`...-dev`, `SET-staging-...`) | `dev`, `staging`, `prod` |
| `target_env` | **Adónde apunta Terraform y los scripts de deploy** | `aws` → AWS real · cualquier otro valor (`floci`) → emulador en `tf_endpoint` |

Configuración actual:

| Ambiente | `target_env` | Destino |
|---|---|---|
| `dev` | `floci` | Floci en `http://floci:4566` |
| `staging` | `aws` | AWS real |
| `prod` | `aws` | AWS real |

> Las credenciales se leen del `.env`. Para `staging`/`prod` pon credenciales reales de AWS en `.env` (ver `.env.example`).

## Estructura

```
local-aws/
├── docker-compose.yml        ← orquesta Floci, Terraform y AWS CLI
├── .env.example              ← copia esto a .env y llena tus valores
├── .gitattributes            ← normaliza finales de línea (LF; .bat en CRLF)
├── .aws/                     ← config de AWS CLI (credenciales NO van a git)
├── infrastructure-dh/        ← código Terraform
│   ├── environments/         ← tfvars por ambiente (dev, staging, prod)
│   ├── modules/              ← storage, messaging, registry, compute, security
│   └── externalResource/     ← layer ZIP y terraform-policy.json
├── lambdas-code-dh/          ← código de las Lambdas (no versionado en este repo)
│   ├── thumbnail-from-img/   ← Python (ZIP)
│   ├── thumbnail-from-pdf/   ← Python (ZIP)
│   ├── split-pdf/            ← Python (ZIP)
│   ├── ms-to-pdf/            ← Docker (imagen)
│   └── html-to-pdf/          ← Docker (imagen)
├── deploy-dh/                ← scripts de deploy para Windows (.bat)
└── deploy-dh-sh/             ← scripts de deploy para Linux / WSL (.sh)
```

## Requisitos

- Docker con **Docker Compose v2** (`docker compose`). En Docker Desktop (Windows) y en WSL ya viene incluido.
  Si solo tienes la v1, reemplaza `docker compose` por `docker-compose` en los comandos.

## Inicio rápido (dev con Floci)

```bash
# 1. Configurar el entorno
cp .env.example .env

# 2. Levantar contenedores
docker compose --profile floci up -d

# 3. Crear infraestructura
docker compose exec terraform sh -c "terraform init && terraform apply -auto-approve -var-file=environments/dev/terraform.tfvars"

# 4. Desplegar Lambdas
# Windows:
deploy-dh\deploy-menu.bat dev
# Linux / WSL:
./deploy-dh-sh/deploy-menu.sh dev
```

En Linux / WSL, los pasos 2 a 4 se pueden hacer de una vez:

```bash
./deploy-dh-sh/all.sh dev
```

## Deploy de Lambdas

Todos los scripts reciben el ambiente como parámetro: `dev` (por defecto), `staging` o `prod`.
Se pueden ejecutar desde cualquier carpeta.

| Windows (`deploy-dh/`) | Linux / WSL (`deploy-dh-sh/`) | Qué hace |
|---|---|---|
| `deploy-menu.bat [env]` | `deploy-menu.sh [env]` | Menú interactivo (si no pasas el ambiente, lo pregunta) |
| `deploy.bat [env]` | `deploy.sh [env]` | Despliega todo (Python + Docker) |
| `deploy-python-lambdas.bat [env]` | `deploy-python-lambdas.sh [env]` | Solo Lambdas Python (thumbnail-from-img, thumbnail-from-pdf, split-pdf) |
| `deploy-docker-lambdas.bat [env]` | `deploy-docker-lambdas.sh [env]` | Solo Lambdas Docker (ms-to-pdf, html-to-pdf) |
| — | `all.sh [env]` | Levanta contenedores + `terraform apply` + deploy completo |
| `common.bat` | `common.sh` | Configuración compartida (no se ejecuta directamente) |

Opciones del menú:
- **1** — Desplegar TODO (Lambdas Python + Docker)
- **2** — Solo Lambdas Python
- **3** — Solo Lambdas Docker
- **0** — Salir

### Qué hacen los scripts según el ambiente

Los scripts leen `target_env` y `tf_endpoint` del `terraform.tfvars` del ambiente elegido:

- **Emulador (`dev`)**: usan `--endpoint-url=<tf_endpoint>`. Las imágenes Docker se etiquetan en local
  (`pdf-converter-dev/...:latest`) porque Floci usa el daemon Docker local.
- **AWS real (`staging`/`prod`)**: no usan endpoint. Para las Lambdas Docker:
  1. buscan la URL del repo ECR (`pdf-converter-<env>/document.conversion.*`),
  2. hacen `docker login` a ECR,
  3. hacen `docker push` de la imagen,
  4. actualizan la Lambda con la URI de ECR.

Las imágenes se construyen con `--platform linux/amd64 --provenance=false` porque Lambda no acepta imágenes multi-plataforma ni con attestations.

## Pendientes

- [ ] **Cambiar de emulador** (Floci ↔ nuevo emulador de AWS): pasar `target_env`/`tf_endpoint` a Terraform con `TF_VAR_*` desde el `.env`, y que el servicio `terraform` no dependa obligatoriamente de Floci.
- [ ] **Reestructurar Lambdas Python**: dejarán de ser un único `index.py`. Hoy los scripts solo crean `function.zip` si no existe, así que hay que borrarlo a mano para desplegar cambios.
- [ ] **Migrar a Python 3.14**:
  - Subir el provider AWS a `~> 6.x`: el 5.x (5.100.0) rechaza `python3.14` (verificado con `terraform validate`).
  - Cambiar `runtime`/`compatible_runtimes` a `python3.14` en `modules/compute/lambdas_python.tf` y `layer.tf`.
  - Reemplazar `externalResource/layer_thumbnail.zip`: el actual está compilado para Python 3.10 (`cpython-310`, Pillow 11.3.0, PyMuPDF 1.26.0).
  - Dockerfiles de `ms-to-pdf` y `html-to-pdf` usan `ubuntu:22.04` (Python 3.10).
  - Verificar que Floci soporte `python3.14`.
- [ ] **Placeholder de Lambdas Docker en AWS real**: `image_uri = public.ecr.aws/lambda/python:3.10` no es válido en AWS (Lambda exige ECR privado). Primera vez: crear ECR (`terraform apply -target=module.registry`), hacer push de la imagen y luego el `apply` completo.

## Documentación

- [COMANDOS_BASICOS.md](COMANDOS_BASICOS.md) — comandos útiles para S3, Lambda, ECR, SQS y logs
