#!/bin/bash
# Deploys the ZIP Lambdas (ZIP_LAMBDA in project.env). The zip is rebuilt on every run.
# Usage: ./deploy-python-lambdas.sh [dev|staging|prod]   (default: dev)
set -e
PROJECT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
source "$PROJECT_DIR/../../scripts/linux/common.sh" "$PROJECT_DIR" "$1"
require_lambdas
mkdir -p "$BUILD_DIR"

mapfile -t ENTRIES < <(project_entries ZIP_LAMBDA)
echo "===== Deploy Python Lambdas ($ENV) ====="

i=0
for entry in "${ENTRIES[@]}"; do
  i=$((i + 1))
  dir="${entry%%:*}"
  fn="${entry#*:}"
  echo "[$i/${#ENTRIES[@]}] $dir -> $fn"

  ls "$LAMBDAS_DIR/$dir/"*.py >/dev/null 2>&1 || { echo "ERROR: no .py files in $LAMBDAS_DIR/$dir"; exit 1; }
  rm -f "$BUILD_DIR/$dir.zip"
  zip -j -q "$BUILD_DIR/$dir.zip" "$LAMBDAS_DIR/$dir/"*.py

  "${AWS_CLI[@]}" lambda update-function-code \
    --function-name "$fn" \
    --zip-file "fileb://$CONTAINER_PROJECT_DIR/.build/$dir.zip" \
    --query FunctionArn \
    --output text
done

echo ""
echo "===== Done ====="
