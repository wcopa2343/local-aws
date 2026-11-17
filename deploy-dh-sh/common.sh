#!/bin/bash
# Configuración compartida por los scripts de deploy.
# Uso: source common.sh <dev|staging|prod>
#
# Lee target_env y tf_endpoint de infrastructure-dh/environments/<env>/terraform.tfvars:
#   target_env = "aws"  -> AWS real (sin --endpoint-url, push de imágenes a ECR)
#   otro valor          -> emulador local (Floci) en tf_endpoint

ENV="${1:-dev}"
case "$ENV" in
  dev|staging|prod) ;;
  *) echo "ERROR: ambiente inválido '$ENV' (usa dev, staging o prod)"; exit 1 ;;
esac

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TFVARS="$ROOT_DIR/infrastructure-dh/environments/$ENV/terraform.tfvars"
[ -f "$TFVARS" ] || { echo "ERROR: no existe $TFVARS"; exit 1; }

tfvar() {
  sed -nE "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"?([^\"]*)\"?.*/\1/p" "$TFVARS" | tr -d '\r'
}

TARGET_ENV="$(tfvar target_env)"
ENDPOINT="$(tfvar tf_endpoint)"
VERSION=0.0.0.SNAPSHOT

if [ "$TARGET_ENV" = "aws" ]; then
  # Ignora AWS_ENDPOINT_URL del docker-compose para ir a AWS real
  AWS_CLI=(docker compose run --rm -T -e AWS_IGNORE_CONFIGURED_ENDPOINT_URLS=true aws-cli)
else
  AWS_CLI=(docker compose run --rm -T aws-cli --endpoint-url="$ENDPOINT")
fi

cd "$ROOT_DIR"
echo ">> Ambiente: $ENV | destino: ${TARGET_ENV} ${ENDPOINT:+($ENDPOINT)}"
