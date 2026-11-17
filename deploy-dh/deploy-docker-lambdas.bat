@echo off
rem Uso: deploy-docker-lambdas.bat [dev|staging|prod]   (por defecto: dev)
setlocal enabledelayedexpansion
call "%~dp0common.bat" %1 || exit /b 1

echo ===== Deploy Docker Lambdas (%ENV%) =====

echo [1/2] Building document-conversion-office...
call :deploy_image ms-to-pdf document-conversion-office document.conversion.office SET-%ENV%-Doodle-ConvertMsDocToPdf || exit /b 1

echo [2/2] Building document-conversion-html...
call :deploy_image html-to-pdf document-conversion-html document.conversion.html SET-%ENV%-Doodle-ConvertHtmlToPdf || exit /b 1

echo.
echo ===== Done =====
endlocal
exit /b 0

rem %1 carpeta en lambdas-code-dh, %2 nombre local de la imagen,
rem %3 sufijo del repo ECR, %4 nombre de la funcion
:deploy_image
set "REPO=pdf-converter-%ENV%/%~3"
docker build --platform linux/amd64 --provenance=false -t %~2:%VERSION% lambdas-code-dh\%~1 || exit /b 1
docker tag %~2:%VERSION% %~2:latest

if /i "%TARGET_ENV%"=="aws" (
    set "REPO_URI="
    for /f "usebackq delims=" %%u in (`%AWS_CLI% ecr describe-repositories --repository-names !REPO! --query "repositories[0].repositoryUri" --output text`) do set "REPO_URI=%%u"
    if not defined REPO_URI (
        echo ERROR: no se encontro el repositorio ECR !REPO!
        exit /b 1
    )
    for /f "delims=/" %%r in ("!REPO_URI!") do set "REGISTRY=%%r"
    %AWS_CLI% ecr get-login-password | docker login --username AWS --password-stdin !REGISTRY! || exit /b 1
    docker tag %~2:latest !REPO_URI!:latest
    docker push !REPO_URI!:latest || exit /b 1
    set "IMAGE_URI=!REPO_URI!:latest"
) else (
    rem Floci usa el daemon Docker local: basta con la etiqueta local
    docker tag %~2:latest !REPO!:latest
    set "IMAGE_URI=!REPO!:latest"
)

%AWS_CLI% lambda update-function-code ^
  --function-name %~4 ^
  --image-uri %IMAGE_URI% ^
  --query FunctionArn ^
  --output text || exit /b 1
%AWS_CLI% lambda get-function ^
  --function-name %~4 ^
  --output text
exit /b %errorlevel%
