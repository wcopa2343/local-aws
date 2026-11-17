#!/bin/bash
# Uso: ./deploy-menu.sh [dev|staging|prod]   (si no se indica, se pregunta)
DIR="$(cd "$(dirname "$0")" && pwd)"

ENV="$1"
if [ -z "$ENV" ]; then
  read -p "Ambiente (dev/staging/prod) [dev]: " ENV
  ENV="${ENV:-dev}"
fi

menu() {
  clear
  echo ""
  echo "====================================="
  echo "     DEPLOY LAMBDAS - MENU ($ENV)"
  echo "====================================="
  echo ""
  echo "1) Desplegar TODO (Python + Docker)"
  echo "2) Solo Lambdas Python"
  echo "3) Solo Lambdas Docker"
  echo "0) Salir"
  echo ""
  echo "====================================="
  read -p "Selecciona una opcion (0-3): " option

  case $option in
    1) bash "$DIR/deploy.sh" "$ENV"; exit $? ;;
    2) bash "$DIR/deploy-python-lambdas.sh" "$ENV"; exit $? ;;
    3) bash "$DIR/deploy-docker-lambdas.sh" "$ENV"; exit $? ;;
    0) exit 0 ;;
    *)
      echo ""
      echo "ERROR: Opcion invalida. Intenta de nuevo."
      sleep 2
      menu
      ;;
  esac
}

menu
