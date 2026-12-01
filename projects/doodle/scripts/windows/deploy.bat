@echo off
rem Deploys everything (Python + Docker).
rem Usage: deploy.bat [dev|staging|prod]   (default: dev)
setlocal
set "ENV=%~1"
if "%ENV%"=="" set "ENV=dev"
call "%~dp0deploy-python-lambdas.bat" %ENV% || exit /b 1
echo.
call "%~dp0deploy-docker-lambdas.bat" %ENV% || exit /b 1
endlocal
