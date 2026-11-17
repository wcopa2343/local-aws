#!/bin/bash
# Levanta contenedores, crea la infraestructura y despliega todas las Lambdas.
# Uso: ./deploy-dh-sh/all.sh [dev|staging|prod]   (por defecto: dev)
set -e
ENV="${1:-dev}"
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR/.."

echo "start ($ENV)"
docker compose --profile floci up -d
docker compose exec terraform sh -c "terraform init && terraform apply -auto-approve -var-file=environments/$ENV/terraform.tfvars"

bash "$DIR/deploy-python-lambdas.sh" "$ENV"
bash "$DIR/deploy-docker-lambdas.sh" "$ENV"

echo "finish"
