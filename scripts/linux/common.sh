#!/bin/bash
# Shared configuration for the deploy scripts of all projects.
# Usage (from a project script):
#   source "<root>/scripts/linux/common.sh" "<project_dir>" <dev|staging|prod>
#
# Reads from projects/<p>/infrastructure/environments/<env>/terraform.tfvars:
#   target_env  = "aws" -> real AWS (no --endpoint-url, images pushed to ECR)
#                 other -> local emulator (Floci) at tf_endpoint
#   env_label   -> label used in names (SET-<env_label>-...)
#
# Defines: ROOT_DIR PROJECT PROJECT_DIR LAMBDAS_DIR BUILD_DIR CONTAINER_PROJECT_DIR
#         ENV TARGET_ENV ENDPOINT ENV_LABEL ENV_LABEL_LC VERSION AWS_CLI (array)
# Functions: project_entries <KEY>, require_lambdas

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROJECT_DIR="$(cd "$1" && pwd)"
PROJECT="$(basename "$PROJECT_DIR")"
LAMBDAS_DIR="$PROJECT_DIR/lambdas"
BUILD_DIR="$PROJECT_DIR/.build"
CONTAINER_PROJECT_DIR="/projects/$PROJECT"
VERSION=0.0.0.SNAPSHOT

ENV="${2:-dev}"
case "$ENV" in
  dev|staging|prod) ;;
  *) echo "ERROR: invalid environment '$ENV' (use dev, staging or prod)"; exit 1 ;;
esac

TFVARS="$PROJECT_DIR/infrastructure/environments/$ENV/terraform.tfvars"
[ -f "$TFVARS" ] || { echo "ERROR: $TFVARS does not exist"; exit 1; }

tfvar() {
  sed -nE "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"?([^\"]*)\"?.*/\1/p" "$TFVARS" | tr -d '\r'
}

TARGET_ENV="$(tfvar target_env)"
ENDPOINT="$(tfvar tf_endpoint)"
ENV_LABEL="$(tfvar env_label)"
[ -n "$ENV_LABEL" ] || { echo "ERROR: env_label missing in $TFVARS"; exit 1; }
ENV_LABEL_LC="${ENV_LABEL,,}"

# project.env values for a key (may repeat), with {label}/{label_lc} replaced
project_entries() {
  grep -E "^$1=" "$PROJECT_DIR/project.env" | cut -d= -f2- | tr -d '\r' \
    | sed -e "s/{label_lc}/$ENV_LABEL_LC/g" -e "s/{label}/$ENV_LABEL/g"
}

require_lambdas() {
  [ -d "$LAMBDAS_DIR" ] || { echo "ERROR: $LAMBDAS_DIR does not exist. Run first: ./setup.sh $PROJECT"; exit 1; }
}

if [ "$TARGET_ENV" = "aws" ]; then
  # Ignore AWS_ENDPOINT_URL from docker-compose to reach real AWS
  AWS_CLI=(docker compose run --rm -T -e AWS_IGNORE_CONFIGURED_ENDPOINT_URLS=true aws-cli)
else
  AWS_CLI=(docker compose run --rm -T aws-cli --endpoint-url="$ENDPOINT")
fi

cd "$ROOT_DIR"
echo ">> Project: $PROJECT | environment: $ENV ($ENV_LABEL) | target: $TARGET_ENV ${ENDPOINT:+($ENDPOINT)}"
