#!/bin/bash
# Builds and deploys the Docker Lambdas (DOCKER_LAMBDA in project.env).
# Usage: ./deploy-docker-lambdas.sh [dev|staging|prod]   (default: dev)
set -e
PROJECT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
source "$PROJECT_DIR/../../scripts/linux/common.sh" "$PROJECT_DIR" "$1"
require_lambdas

# $1 repo folder (= local image name), $2 ECR repo, $3 function name
deploy_image() {
  local dir="$1" repo="$2" fn="$3" image_uri

  docker build --platform linux/amd64 --provenance=false \
    -t "$dir:$VERSION" "$LAMBDAS_DIR/$dir"
  docker tag "$dir:$VERSION" "$dir:latest"

  if [ "$TARGET_ENV" = "aws" ]; then
    local repo_uri
    repo_uri="$("${AWS_CLI[@]}" ecr describe-repositories --repository-names "$repo" \
      --query 'repositories[0].repositoryUri' --output text | tr -d '\r')"
    "${AWS_CLI[@]}" ecr get-login-password | docker login --username AWS --password-stdin "${repo_uri%%/*}"
    docker tag "$dir:latest" "$repo_uri:latest"
    docker push "$repo_uri:latest"
    image_uri="$repo_uri:latest"
  else
    # Floci uses the local Docker daemon: the local tag is enough
    docker tag "$dir:latest" "$repo:latest"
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

mapfile -t ENTRIES < <(project_entries DOCKER_LAMBDA)
echo "===== Deploy Docker Lambdas ($ENV) ====="

i=0
for entry in "${ENTRIES[@]}"; do
  i=$((i + 1))
  IFS=: read -r dir repo fn <<<"$entry"
  echo "[$i/${#ENTRIES[@]}] $dir -> $fn"
  deploy_image "$dir" "$repo" "$fn"
done

echo ""
echo "===== Done ====="
