#!/bin/bash
# Uso: ./deploy-docker-lambdas.sh [dev|staging|prod]   (por defecto: dev)
set -e
source "$(dirname "$0")/common.sh" "$1"

# $1 carpeta en lambdas-code-dh, $2 nombre local de la imagen,
# $3 sufijo del repo ECR, $4 nombre de la función, resto: flags extra de docker build
deploy_image() {
  local dir="$1" name="$2" repo="pdf-converter-$ENV/$3" fn="$4"
  shift 4

  docker build --platform linux/amd64 --provenance=false "$@" \
    -t "$name:$VERSION" "lambdas-code-dh/$dir"
  docker tag "$name:$VERSION" "$name:latest"

  local image_uri
  if [ "$TARGET_ENV" = "aws" ]; then
    local repo_uri
    repo_uri="$("${AWS_CLI[@]}" ecr describe-repositories --repository-names "$repo" \
      --query 'repositories[0].repositoryUri' --output text | tr -d '\r')"
    "${AWS_CLI[@]}" ecr get-login-password | docker login --username AWS --password-stdin "${repo_uri%%/*}"
    docker tag "$name:latest" "$repo_uri:latest"
    docker push "$repo_uri:latest"
    image_uri="$repo_uri:latest"
  else
    # Floci usa el daemon Docker local: basta con la etiqueta local
    docker tag "$name:latest" "$repo:latest"
    image_uri="$repo:latest"
  fi

  "${AWS_CLI[@]}" lambda update-function-code \
    --function-name "$fn" \
    --image-uri "$image_uri" \
    --query FunctionArn \
    --output text
  "${AWS_CLI[@]}" lambda get-function \
    --function-name "$fn" \
    --output text
}

echo "===== Deploy Docker Lambdas ($ENV) ====="

echo "[1/2] Building document-conversion-office..."
deploy_image ms-to-pdf document-conversion-office document.conversion.office \
  "SET-$ENV-Doodle-ConvertMsDocToPdf" --pull --no-cache

echo "[2/2] Building document-conversion-html..."
deploy_image html-to-pdf document-conversion-html document.conversion.html \
  "SET-$ENV-Doodle-ConvertHtmlToPdf"

echo ""
echo "===== Done ====="
