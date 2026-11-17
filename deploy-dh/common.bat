@echo off
rem Configuracion compartida por los scripts de deploy.
rem Uso (desde otro .bat con "setlocal enabledelayedexpansion"):
rem   call "%~dp0common.bat" <dev|staging|prod>
rem Define: ENV, TARGET_ENV, ENDPOINT, VERSION, AWS_CLI y deja el cwd en la raiz.
rem   target_env = "aws" -> AWS real (sin --endpoint-url, push de imagenes a ECR)
rem   otro valor         -> emulador local (Floci) en tf_endpoint

set "ENV=%~1"
if "%ENV%"=="" set "ENV=dev"
if /i not "%ENV%"=="dev" if /i not "%ENV%"=="staging" if /i not "%ENV%"=="prod" (
    echo ERROR: ambiente invalido "%ENV%" - usa dev, staging o prod
    exit /b 1
)

set "TFVARS=%~dp0..\infrastructure-dh\environments\%ENV%\terraform.tfvars"
if not exist "%TFVARS%" (
    echo ERROR: no existe %TFVARS%
    exit /b 1
)

set "TARGET_ENV="
set "ENDPOINT="
for /f "usebackq tokens=1,* delims==" %%a in ("%TFVARS%") do (
    set "k=%%a"
    set "v=%%b"
    set "k=!k: =!"
    if defined v (
        set "v=!v: =!"
        for %%q in (!v!) do set "v=%%~q"
    )
    if "!k!"=="target_env" set "TARGET_ENV=!v!"
    if "!k!"=="tf_endpoint" set "ENDPOINT=!v!"
)

set "VERSION=0.0.0.SNAPSHOT"
if /i "%TARGET_ENV%"=="aws" (
    rem Ignora AWS_ENDPOINT_URL del docker-compose para ir a AWS real
    set "AWS_CLI=docker compose run --rm -T -e AWS_IGNORE_CONFIGURED_ENDPOINT_URLS=true aws-cli"
) else (
    set "AWS_CLI=docker compose run --rm -T aws-cli --endpoint-url=%ENDPOINT%"
)

cd /d "%~dp0.."
echo ^>^> Ambiente: %ENV% ^| destino: %TARGET_ENV% %ENDPOINT%
exit /b 0
