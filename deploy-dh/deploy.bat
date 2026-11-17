@echo off
rem Despliega todo (Python + Docker).
rem Uso: deploy.bat [dev|staging|prod]   (por defecto: dev)
setlocal
set "ENV=%~1"
if "%ENV%"=="" set "ENV=dev"
call "%~dp0deploy-python-lambdas.bat" %ENV% || exit /b 1
echo.
call "%~dp0deploy-docker-lambdas.bat" %ENV% || exit /b 1
endlocal
