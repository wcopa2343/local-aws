#!/bin/bash
# Initial setup: checks requirements, creates .env and clones/updates the Lambda code.
# Safe to run as many times as you want: it never deletes or overwrites anything.
# Usage: ./setup.sh [project]   (default: doodle)
set -e
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT="${1:-doodle}"
PROJECT_DIR="$ROOT_DIR/projects/$PROJECT"
LAMBDAS_DIR="$PROJECT_DIR/lambdas"
cd "$ROOT_DIR"

fail() { echo "ERROR: $*"; exit 1; }
conf() { grep -E "^$1=" "$PROJECT_DIR/project.env" | head -1 | cut -d= -f2- | tr -d '\r'; }

[ -f "$PROJECT_DIR/project.env" ] || fail "project '$PROJECT' does not exist ($PROJECT_DIR/project.env)"

echo "===== Setup: $PROJECT ====="

echo "[1/3] Requirements..."
command -v docker >/dev/null 2>&1 || fail "docker not found"
docker compose version >/dev/null 2>&1 || fail "Docker Compose v2 (docker compose) not found"
command -v git >/dev/null 2>&1 || fail "git not found"
command -v zip >/dev/null 2>&1 || fail "zip not found (sudo apt install zip)"
echo "      OK: docker, docker compose, git, zip"

echo "[2/3] .env file..."
if [ -f .env ]; then
  echo "      .env already exists (left unchanged)"
else
  cp .env.example .env
  echo "      .env created from .env.example"
fi

echo "[3/3] Lambda code in projects/$PROJECT/lambdas..."
REPO_URL="$(conf LAMBDAS_REPO_URL)"
REPO_BRANCH="$(conf LAMBDAS_REPO_BRANCH)"
[ -n "$REPO_URL" ] || fail "LAMBDAS_REPO_URL missing in project.env"

if [ ! -e "$LAMBDAS_DIR" ]; then
  git clone --branch "${REPO_BRANCH:-main}" "$REPO_URL" "$LAMBDAS_DIR"
elif [ -d "$LAMBDAS_DIR/.git" ]; then
  branch="$(git -C "$LAMBDAS_DIR" branch --show-current)"
  echo "      already exists (branch: ${branch:-detached}); updating with git pull --ff-only..."
  if ! git -C "$LAMBDAS_DIR" pull --ff-only; then
    echo "      WARNING: could not update (local changes or diverged branch). Using the local code as is."
  fi
else
  fail "$LAMBDAS_DIR exists but is not a git repo. Move or rename it and run again (nothing is deleted)."
fi

cat <<NEXT

===== Setup complete =====
Next steps (dev with Floci):
  docker compose --profile floci up -d
  docker compose exec terraform sh -c "terraform init -upgrade && terraform apply -var-file=environments/dev/terraform.tfvars"
  ./projects/$PROJECT/scripts/linux/deploy-menu.sh dev

Or everything at once:
  ./projects/$PROJECT/scripts/linux/all.sh dev
NEXT
