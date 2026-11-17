#!/bin/bash
# Uso: ./deploy-python-lambdas.sh [dev|staging|prod]   (por defecto: dev)
set -e
source "$(dirname "$0")/common.sh" "$1"

deploy_zip() { # $1 carpeta en lambdas-code-dh, $2 nombre de la función
  (cd "lambdas-code-dh/$1" && { [ -f function.zip ] || zip -r function.zip index.py; })
  "${AWS_CLI[@]}" lambda update-function-code \
    --function-name "$2" \
    --zip-file "fileb:///workspace/lambdas-code-dh/$1/function.zip" \
    --query FunctionArn \
    --output text
}

echo "===== Deploy Python Lambdas ($ENV) ====="

echo "[1/3] thumbnail-from-img..."
deploy_zip thumbnail-from-img "generateThumbnailsFromImage-$ENV"

echo "[2/3] thumbnail-from-pdf..."
deploy_zip thumbnail-from-pdf "generateThumbnailsFromPdf-$ENV"

echo "[3/3] split-pdf..."
deploy_zip split-pdf "SET-$ENV-splitPdfToImages"

echo ""
echo "===== Done ====="
