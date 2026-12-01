@echo off
rem Usage: deploy-menu.bat [dev|staging|prod]   (asked if not given)
setlocal enabledelayedexpansion

set "ENV=%~1"
if "%ENV%"=="" (
    set /p ENV="Environment (dev/staging/prod) [dev]: "
)
if "!ENV!"=="" set "ENV=dev"

:menu
cls
echo.
echo =====================================
echo     DEPLOY LAMBDAS - MENU (!ENV!)
echo =====================================
echo.
echo 1) Deploy ALL (Python + Docker)
echo 2) Python Lambdas only
echo 3) Docker Lambdas only
echo 0) Exit
echo.
echo =====================================
set "option="
set /p option="Select an option (0-3): "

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
    echo ERROR: Invalid option. Try again.
    timeout /t 2 /nobreak
    goto menu
)
