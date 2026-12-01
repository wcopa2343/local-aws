# Local AWS Dev Environment

Local AWS development environment using [Floci](https://floci.io/aws/), Terraform and AWS CLI, orchestrated with Docker Compose.
Supports **multiple projects**: each one lives in `projects/<project>/` with its infrastructure, scripts and code.

Current project: **`doodle`** (thumbnail and PDF conversion Lambdas from the [`set/doodle/aws-lambda`](https://git.digitalharbor.us/set/doodle/aws-lambda) repo).

## Versions

| Component | Version |
|---|---|
| Floci (AWS emulator) | `floci/floci:2.5.0` |
| Terraform | `hashicorp/terraform:1.17.2` |
| AWS CLI | `amazon/aws-cli:2.40.4` |
| Terraform AWS provider | `hashicorp/aws ~> 6.0` |
| Python Lambda runtime | `python3.14` |

Image versions are pinned in `docker-compose.yml`.

## Structure

```
local-aws/
├── docker-compose.yml            ← shared: Floci, Terraform, AWS CLI
├── .env.example                  ← copy to .env (setup does it for you)
├── setup.sh / setup.bat          ← initial setup
├── scripts/                      ← logic shared by all projects
│   ├── linux/common.sh
│   └── windows/common.bat
├── docs/
│   ├── COMANDOS_BASICOS.md       ← useful commands (S3, Lambda, ECR, SQS, logs)
│   └── ssd/restructure/          ← restructure SDD
└── projects/
    └── doodle/
        ├── project.env           ← Lambda repo + folder → function mapping
        ├── infrastructure/       ← project Terraform
        │   ├── environments/{dev,staging,prod}/terraform.tfvars
        │   ├── modules/          ← storage, messaging, registry, compute, security
        │   └── external-resources/  ← layer (python3.14) and terraform-policy.json
        ├── lambdas/              ← aws-lambda clone (created by setup; not versioned here)
        ├── .build/               ← zips generated on every deploy (not versioned)
        └── scripts/
            ├── linux/            ← deploy for Linux / WSL (.sh)
            └── windows/          ← deploy for Windows (.bat)
```

## Requirements

- Docker with **Docker Compose v2** (`docker compose`).
- `git` with access to `git.digitalharbor.us` (see [Git credentials](#git-credentials)).
- On Linux / WSL: `zip`.

## Quick start (dev with Floci)

```bash
# 1. Setup: checks requirements, creates .env and clones the Lambda code
./setup.sh                      # Windows: setup.bat

# 2. Everything at once: starts containers + terraform apply + deploy
./projects/doodle/scripts/linux/all.sh dev
```

> **Windows:** there is no `all.bat` yet. After `setup.bat`, follow the step-by-step commands below and use `deploy-menu.bat`.
>
> **First run is slow:** the full deploy builds the Docker Lambda images (`generate-pdf-from-ms`, `generate-pdf-from-html`, which include LibreOffice). To deploy only the Python Lambdas, use `deploy-python-lambdas.sh dev` (Windows: `deploy-python-lambdas.bat dev`).

Or step by step:

```bash
docker compose --profile floci up -d
docker compose exec terraform sh -c "terraform init -upgrade && terraform apply -var-file=environments/dev/terraform.tfvars"
./projects/doodle/scripts/linux/deploy-menu.sh dev     # Windows: projects\doodle\scripts\windows\deploy-menu.bat dev
```

> The `terraform` container works in `projects/${PROJECT}/infrastructure` (`PROJECT` in `.env`, default `doodle`).

### Check, stop and reset

```bash
docker compose --profile floci ps                                 # container status (floci must be "healthy")
docker compose run --rm aws-cli lambda list-functions --query "Functions[].FunctionName"
docker compose run --rm aws-cli s3 ls

docker compose --profile floci down                               # stop (Floci state is kept)
docker compose --profile floci down -v                            # stop and DELETE Floci state
```

> After `down -v`, Floci starts empty but the local `terraform.tfstate` still lists the old resources. Run `terraform apply` again (or `all.sh dev`) to recreate them.

More commands: [docs/COMANDOS_BASICOS.md](docs/COMANDOS_BASICOS.md).

## Environments

Each environment has its own `projects/doodle/infrastructure/environments/<env>/terraform.tfvars`:

| Variable | dev | staging | prod | Purpose |
|---|---|---|---|---|
| `target_env` | `floci` | `aws` | `aws` | Where Terraform and the scripts point to (`aws` = real AWS; anything else = emulator at `tf_endpoint`) |
| `env_label` | `LE` | `STAGING` | `PROD` | Label used in names: `SET-<env_label>-…` |
| `lifecycle_prefix` | `""` | `""` | `"share/"` | What expires after 2 days in the bucket (`""` = everything) |

For `staging`/`prod`, put real AWS credentials in `.env` (see `.env.example`).

> ⚠️ **Staging/prod are not ready for a first deploy yet:** `terraform apply` fails when creating the Docker Lambdas (`SET-*-SS-MS-To-PDF`, `SET-*-SS-HTML-To-PDF`). Their `image_uri` is hardcoded to a public placeholder (`public.ecr.aws/lambda/python:3.10`), and real AWS only accepts private ECR images. Pushing the images to ECR first does not help, because Terraform still uses the placeholder. This needs a Terraform change first (see [Pending](#pending)). The rest of the resources (S3, SQS, ECR, IAM, layer, ZIP Lambdas) are not affected.
>
> `docker compose --profile floci up -d` also starts Floci, even though staging/prod don't use it: the `terraform` container depends on it (see [Pending](#pending)).

## Resources (doodle project)

| Type | Name (`{label}` = env_label) |
|---|---|
| S3 | `dh-set-{env}-doodle` (2-day expiration) |
| ZIP Lambda | `SET-{label}-thumbnailsFromImage`, `SET-{label}-thumbnailsFromPdf`, `SET-{label}-splitPdfToImages`, `SET-{label}-PDF-FROM-IMAGE` |
| Docker Lambda | `SET-{label}-SS-MS-To-PDF`, `SET-{label}-SS-HTML-To-PDF` |
| Layer | `SET-{label}-Doodle-pillow-pymupdf` (python3.14) |
| SQS | `SET-{label}-<function>-queue` (thumbnailsFromImage, thumbnailsFromPdf, SS-MS-To-PDF, SS-HTML-To-PDF) |
| ECR | `set-{lowercase label}-ss/ms-to-pdf`, `…/html-to-pdf` |
| IAM | `SET-{label}-Doodle-lambda-role` / `-policy` |

Full details: [docs/ssd/restructure/resources.md](docs/ssd/restructure/resources.md).

## Lambda deploy

All scripts take the environment: `dev` (default), `staging` or `prod`, and can be run from any folder.

| Windows (`projects/doodle/scripts/windows/`) | Linux / WSL (`projects/doodle/scripts/linux/`) | What it does |
|---|---|---|
| `deploy-menu.bat [env]` | `deploy-menu.sh [env]` | Interactive menu |
| `deploy.bat [env]` | `deploy.sh [env]` | Python + Docker |
| `deploy-python-lambdas.bat [env]` | `deploy-python-lambdas.sh [env]` | ZIP Lambdas only |
| `deploy-docker-lambdas.bat [env]` | `deploy-docker-lambdas.sh [env]` | Docker Lambdas only |
| — | `all.sh [env]` | Containers + `terraform apply` + full deploy |

Which Lambdas are deployed, and under which name, is defined in **`projects/doodle/project.env`** (`ZIP_LAMBDA` / `DOCKER_LAMBDA`).

### How a code change gets deployed

1. Edit the code in `projects/doodle/lambdas/<folder>/` (it is a regular clone: branches, commit and push to the `aws-lambda` repo).
2. Run the deploy (`deploy-python-lambdas` or `deploy-docker-lambdas`).
   - **ZIP:** the zip is **rebuilt on every deploy** from the folder's `.py` files.
   - **Docker:** the image is built from the folder's code.
3. No `terraform apply` is needed for code changes (Terraform ignores the deployed code).

### Per environment

- **Emulator (dev):** `--endpoint-url=<tf_endpoint>`; Docker images are tagged locally (`set-le-ss/…:latest`) because Floci uses the local Docker daemon.
- **Real AWS (staging/prod):** no endpoint. Docker Lambdas log in to ECR, push the image and are updated with the ECR URI.

## Git credentials

`setup` clones over HTTPS. On Windows, git uses the Credential Manager. On **WSL**, if `git clone`/`git pull` ask for a username, you can reuse the Windows credentials:

```bash
git config --global credential.helper "/mnt/c/Program\ Files/Git/mingw64/bin/git-credential-manager.exe"
```

## New project

1. Create `projects/<new>/` with `project.env`, `infrastructure/` and `scripts/` (follow the shape of `doodle`).
2. Run `./setup.sh <new>` and set `PROJECT=<new>` in `.env` for the Terraform container.

## Pending

- [ ] **`all.sh` modes**: `all.sh code` (code only) and `all.sh infra` (infra + deploy); `all.bat` for Windows. See [tasks.md](docs/ssd/restructure/tasks.md).
- [ ] **Switch emulator** (Floci ↔ new AWS emulator): pass `target_env`/`tf_endpoint` via `TF_VAR_*` and make `terraform` not depend on Floci.
- [ ] **Docker Lambda placeholder on real AWS**: `image_uri = public.ecr.aws/lambda/python:3.10` (hardcoded in `modules/compute/lambdas_docker.tf`) is not valid on AWS (Lambda requires a private ECR). Proposed fix: when `target_env = "aws"`, use `<ecr repo url>:latest` instead, and on the first deploy run `terraform apply -target=module.registry`, push the images, then run the full `apply`.
- [ ] **Docker Lambda images** (`generate-pdf-from-ms`, `generate-pdf-from-html`) are still on `ubuntu:22.04` (Python 3.10); this is changed in the `aws-lambda` repo.

## Documentation

- [docs/COMANDOS_BASICOS.md](docs/COMANDOS_BASICOS.md) — useful commands for S3, Lambda, ECR, SQS and logs
- [docs/ssd/restructure/](docs/ssd/restructure/README.md) — restructure SDD (requirements, design, decisions, tasks)
