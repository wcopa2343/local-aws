#!/bin/bash

menu() {
  clear
  echo ""
  echo "====================================="
  echo "     DEPLOY LAMBDAS - MENU"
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
    1)
      bash deploy.sh
      exit $?
      ;;
    2)
      bash deploy-python-lambdas.sh
      exit $?
      ;;
    3)
      bash deploy-docker-lambdas.sh
      exit $?
      ;;
    0)
      exit 0
      ;;
    *)
      echo ""
      echo "ERROR: Opcion invalida. Intenta de nuevo."
      sleep 2
      menu
      ;;
  esac
}

menu
