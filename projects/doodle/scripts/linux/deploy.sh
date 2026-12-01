#!/bin/bash
# Deploys everything (Python + Docker).
# Usage: ./deploy.sh [dev|staging|prod]   (default: dev)
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
bash "$DIR/deploy-python-lambdas.sh" "${1:-dev}"
echo ""
bash "$DIR/deploy-docker-lambdas.sh" "${1:-dev}"
