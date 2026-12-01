@echo off
rem Builds and deploys the Docker Lambdas (DOCKER_LAMBDA in project.env).
rem Usage: deploy-docker-lambdas.bat [dev|staging|prod]   (default: dev)
setlocal enabledelayedexpansion
call "%~dp0..\..\..\..\scripts\windows\common.bat" "%~dp0..\.." %1 || exit /b 1
if not exist "%LAMBDAS_DIR%\" (
    echo ERROR: %LAMBDAS_DIR% does not exist. Run first: setup.bat %PROJECT%
    exit /b 1
)

echo ===== Deploy Docker Lambdas (%ENV%) =====
for /f "usebackq tokens=1,* delims==" %%a in ("%PROJECT_DIR%\project.env") do (
    if "%%a"=="DOCKER_LAMBDA" (
        set "entry=%%b"
        set "entry=!entry:{label_lc}=%ENV_LABEL_LC%!"
        set "entry=!entry:{label}=%ENV_LABEL%!"
        for /f "tokens=1,2,3 delims=:" %%x in ("!entry!") do (
            echo [*] %%x -^> %%z
            call :deploy_image %%x %%y %%z || exit /b 1
        )
    )
)

echo.
echo ===== Done =====
endlocal
exit /b 0

rem %1 repo folder (= local image), %2 ECR repo, %3 function name
:deploy_image
docker build --platform linux/amd64 --provenance=false -t %~1:%VERSION% "%LAMBDAS_DIR%\%~1" || exit /b 1
docker tag %~1:%VERSION% %~1:latest

if /i "%TARGET_ENV%"=="aws" (
    set "REPO_URI="
    for /f "usebackq delims=" %%u in (`%AWS_CLI% ecr describe-repositories --repository-names %~2 --query "repositories[0].repositoryUri" --output text`) do set "REPO_URI=%%u"
    if not defined REPO_URI (
        echo ERROR: ECR repository %~2 not found
        exit /b 1
    )
    for /f "delims=/" %%r in ("!REPO_URI!") do set "REGISTRY=%%r"
    %AWS_CLI% ecr get-login-password | docker login --username AWS --password-stdin !REGISTRY! || exit /b 1
    docker tag %~1:latest !REPO_URI!:latest
    docker push !REPO_URI!:latest || exit /b 1
    set "IMAGE_URI=!REPO_URI!:latest"
) else (
    rem Floci uses the local Docker daemon: the local tag is enough
    docker tag %~1:latest %~2:latest
    set "IMAGE_URI=%~2:latest"
)

%AWS_CLI% lambda update-function-code ^
  --function-name %~3 ^
  --image-uri %IMAGE_URI% ^
  --query FunctionArn ^
  --output text || exit /b 1
%AWS_CLI% lambda get-function ^
  --function-name %~3 ^
  --output text
exit /b %errorlevel%
