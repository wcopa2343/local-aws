@echo off
rem Shared configuration for the deploy scripts of all projects.
rem Usage (from a project .bat with "setlocal enabledelayedexpansion"):
rem   call "<root>\scripts\windows\common.bat" "<project_dir>" <dev|staging|prod>
rem Defines: ROOT_DIR PROJECT PROJECT_DIR LAMBDAS_DIR BUILD_DIR CONTAINER_PROJECT_DIR
rem         ENV TARGET_ENV ENDPOINT ENV_LABEL ENV_LABEL_LC VERSION AWS_CLI
rem and leaves the cwd at the repo root.
rem   target_env = "aws" -> real AWS (no --endpoint-url, images pushed to ECR)
rem   any other value    -> local emulator (Floci) at tf_endpoint

for %%I in ("%~dp0..\..") do set "ROOT_DIR=%%~fI"
for %%I in ("%~1") do set "PROJECT_DIR=%%~fI"
for %%I in ("%PROJECT_DIR%") do set "PROJECT=%%~nxI"
set "LAMBDAS_DIR=%PROJECT_DIR%\lambdas"
set "BUILD_DIR=%PROJECT_DIR%\.build"
set "CONTAINER_PROJECT_DIR=/projects/%PROJECT%"
set "VERSION=0.0.0.SNAPSHOT"

set "ENV=%~2"
if "%ENV%"=="" set "ENV=dev"
if /i not "%ENV%"=="dev" if /i not "%ENV%"=="staging" if /i not "%ENV%"=="prod" (
    echo ERROR: invalid environment "%ENV%" - use dev, staging or prod
    exit /b 1
)

set "TFVARS=%PROJECT_DIR%\infrastructure\environments\%ENV%\terraform.tfvars"
if not exist "%TFVARS%" (
    echo ERROR: %TFVARS% does not exist
    exit /b 1
)

set "TARGET_ENV="
set "ENDPOINT="
set "ENV_LABEL="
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
    if "!k!"=="env_label" set "ENV_LABEL=!v!"
)
if not defined ENV_LABEL (
    echo ERROR: env_label missing in %TFVARS%
    exit /b 1
)

rem env_label in lowercase (for ECR); cmd string replace is case-insensitive
set "ENV_LABEL_LC=%ENV_LABEL%"
for %%L in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do set "ENV_LABEL_LC=!ENV_LABEL_LC:%%L=%%L!"

if /i "%TARGET_ENV%"=="aws" (
    rem Ignore AWS_ENDPOINT_URL from docker-compose to reach real AWS
    set "AWS_CLI=docker compose run --rm -T -e AWS_IGNORE_CONFIGURED_ENDPOINT_URLS=true aws-cli"
) else (
    set "AWS_CLI=docker compose run --rm -T aws-cli --endpoint-url=%ENDPOINT%"
)

cd /d "%ROOT_DIR%"
echo ^>^> Project: %PROJECT% ^| environment: %ENV% (%ENV_LABEL%) ^| target: %TARGET_ENV% %ENDPOINT%
exit /b 0
