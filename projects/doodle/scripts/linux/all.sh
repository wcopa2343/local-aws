#!/bin/bash
# Starts the containers, applies the infrastructure and deploys all Lambdas.
# Usage: ./projects/doodle/scripts/linux/all.sh [dev|staging|prod]   (default: dev)
set -e
ENV="${1:-dev}"
DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$DIR/../.." && pwd)"
PROJECT="$(basename "$PROJECT_DIR")"
cd "$PROJECT_DIR/../.."

[ -d "$PROJECT_DIR/lambdas" ] || { echo "ERROR: the Lambda code is missing. Run first: ./setup.sh $PROJECT"; exit 1; }

echo "start ($PROJECT / $ENV)"
docker compose --profile floci up -d
docker compose exec -T -w "/projects/$PROJECT/infrastructure" terraform sh -c \
  "terraform init -upgrade -input=false && terraform apply -auto-approve -var-file=environments/$ENV/terraform.tfvars"

bash "$DIR/deploy-python-lambdas.sh" "$ENV"
bash "$DIR/deploy-docker-lambdas.sh" "$ENV"

echo "finish"
