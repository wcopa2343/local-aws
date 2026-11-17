#!/bin/bash
# Despliega todo (Python + Docker).
# Uso: ./deploy.sh [dev|staging|prod]   (por defecto: dev)
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
bash "$DIR/deploy-python-lambdas.sh" "${1:-dev}"
echo ""
bash "$DIR/deploy-docker-lambdas.sh" "${1:-dev}"
