@echo off
rem Uso: deploy-menu.bat [dev|staging|prod]   (si no se indica, se pregunta)
setlocal enabledelayedexpansion

set "ENV=%~1"
if "%ENV%"=="" (
    set /p ENV="Ambiente (dev/staging/prod) [dev]: "
)
if "!ENV!"=="" set "ENV=dev"

:menu
cls
echo.
echo =====================================
echo     DEPLOY LAMBDAS - MENU (!ENV!)
echo =====================================
echo.
echo 1) Desplegar TODO (Python + Docker)
echo 2) Solo Lambdas Python
echo 3) Solo Lambdas Docker
echo 0) Salir
echo.
echo =====================================
set "option="
set /p option="Selecciona una opcion (0-3): "

if "!option!"=="1" (
    call "%~dp0deploy.bat" !ENV!
    exit /b !errorlevel!
) else if "!option!"=="2" (
    call "%~dp0deploy-python-lambdas.bat" !ENV!
    exit /b !errorlevel!
) else if "!option!"=="3" (
    call "%~dp0deploy-docker-lambdas.bat" !ENV!
    exit /b !errorlevel!
) else if "!option!"=="0" (
    exit /b 0
) else (
    echo.
    echo ERROR: Opcion invalida. Intenta de nuevo.
    timeout /t 2 /nobreak
    goto menu
)
