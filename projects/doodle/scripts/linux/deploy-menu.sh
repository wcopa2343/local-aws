#!/bin/bash
# Usage: ./deploy-menu.sh [dev|staging|prod]   (asked if not given)
DIR="$(cd "$(dirname "$0")" && pwd)"

ENV="$1"
if [ -z "$ENV" ]; then
  read -p "Environment (dev/staging/prod) [dev]: " ENV
  ENV="${ENV:-dev}"
fi

menu() {
  clear
  echo ""
  echo "====================================="
  echo "     DEPLOY LAMBDAS - MENU ($ENV)"
  echo "====================================="
  echo ""
  echo "1) Deploy ALL (Python + Docker)"
  echo "2) Python Lambdas only"
  echo "3) Docker Lambdas only"
  echo "0) Exit"
  echo ""
  echo "====================================="
  read -p "Select an option (0-3): " option

  case $option in
    1) bash "$DIR/deploy.sh" "$ENV"; exit $? ;;
    2) bash "$DIR/deploy-python-lambdas.sh" "$ENV"; exit $? ;;
    3) bash "$DIR/deploy-docker-lambdas.sh" "$ENV"; exit $? ;;
    0) exit 0 ;;
    *)
      echo ""
      echo "ERROR: Invalid option. Try again."
      sleep 2
      menu
      ;;
  esac
}

menu
