@echo off
rem Initial setup: checks requirements, creates .env and clones/updates the Lambda code.
rem Safe to run as many times as you want: it never deletes or overwrites anything.
rem Usage: setup.bat [project]   (default: doodle)
setlocal enabledelayedexpansion
cd /d "%~dp0"
set "PROJECT=%~1"
if "%PROJECT%"=="" set "PROJECT=doodle"
set "PROJECT_DIR=%~dp0projects\%PROJECT%"
set "LAMBDAS_DIR=%PROJECT_DIR%\lambdas"

if not exist "%PROJECT_DIR%\project.env" (
    echo ERROR: project '%PROJECT%' does not exist ^(%PROJECT_DIR%\project.env^)
    exit /b 1
)

echo ===== Setup: %PROJECT% =====

echo [1/3] Requirements...
where docker >nul 2>nul || (echo ERROR: docker not found& exit /b 1)
docker compose version >nul 2>nul || (echo ERROR: Docker Compose v2 ^(docker compose^) not found& exit /b 1)
where git >nul 2>nul || (echo ERROR: git not found& exit /b 1)
echo       OK: docker, docker compose, git

echo [2/3] .env file...
if exist .env (
    echo       .env already exists ^(left unchanged^)
) else (
    copy /y .env.example .env >nul
    echo       .env created from .env.example
)

echo [3/3] Lambda code in projects\%PROJECT%\lambdas...
set "REPO_URL="
set "REPO_BRANCH="
for /f "usebackq tokens=1,* delims==" %%a in ("%PROJECT_DIR%\project.env") do (
    if "%%a"=="LAMBDAS_REPO_URL" if not defined REPO_URL set "REPO_URL=%%b"
    if "%%a"=="LAMBDAS_REPO_BRANCH" if not defined REPO_BRANCH set "REPO_BRANCH=%%b"
)
if not defined REPO_URL (
    echo ERROR: LAMBDAS_REPO_URL missing in project.env
    exit /b 1
)
if not defined REPO_BRANCH set "REPO_BRANCH=main"

if not exist "%LAMBDAS_DIR%\" (
    git clone --branch %REPO_BRANCH% %REPO_URL% "%LAMBDAS_DIR%" || exit /b 1
) else if exist "%LAMBDAS_DIR%\.git\" (
    echo       already exists; updating with git pull --ff-only...
    git -C "%LAMBDAS_DIR%" pull --ff-only || echo       WARNING: could not update ^(local changes or diverged branch^). Using the local code as is.
) else (
    echo ERROR: %LAMBDAS_DIR% exists but is not a git repo. Move or rename it and run again ^(nothing is deleted^).
    exit /b 1
)

echo.
echo ===== Setup complete =====
echo Next steps (dev with Floci):
echo   docker compose --profile floci up -d
echo   docker compose exec terraform sh -c "terraform init -upgrade && terraform apply -var-file=environments/dev/terraform.tfvars"
echo   projects\%PROJECT%\scripts\windows\deploy-menu.bat dev
endlocal
exit /b 0
