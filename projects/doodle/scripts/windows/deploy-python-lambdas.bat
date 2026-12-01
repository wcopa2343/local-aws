@echo off
rem Deploys the ZIP Lambdas (ZIP_LAMBDA in project.env). The zip is rebuilt on every run.
rem Usage: deploy-python-lambdas.bat [dev|staging|prod]   (default: dev)
setlocal enabledelayedexpansion
call "%~dp0..\..\..\..\scripts\windows\common.bat" "%~dp0..\.." %1 || exit /b 1
if not exist "%LAMBDAS_DIR%\" (
    echo ERROR: %LAMBDAS_DIR% does not exist. Run first: setup.bat %PROJECT%
    exit /b 1
)
if not exist "%BUILD_DIR%\" mkdir "%BUILD_DIR%"

echo ===== Deploy Python Lambdas (%ENV%) =====
for /f "usebackq tokens=1,* delims==" %%a in ("%PROJECT_DIR%\project.env") do (
    if "%%a"=="ZIP_LAMBDA" (
        set "entry=%%b"
        set "entry=!entry:{label_lc}=%ENV_LABEL_LC%!"
        set "entry=!entry:{label}=%ENV_LABEL%!"
        for /f "tokens=1,2 delims=:" %%x in ("!entry!") do (
            echo [*] %%x -^> %%y
            call :deploy_zip %%x %%y || exit /b 1
        )
    )
)

echo.
echo ===== Done =====
endlocal
exit /b 0

rem %1 repo folder, %2 function name
:deploy_zip
if not exist "%LAMBDAS_DIR%\%~1\*.py" (
    echo ERROR: no .py files in %LAMBDAS_DIR%\%~1
    exit /b 1
)
if exist "%BUILD_DIR%\%~1.zip" del /q "%BUILD_DIR%\%~1.zip"
powershell -NoProfile -Command "Compress-Archive -Force -Path '%LAMBDAS_DIR%\%~1\*.py' -DestinationPath '%BUILD_DIR%\%~1.zip'" || exit /b 1
%AWS_CLI% lambda update-function-code ^
  --function-name %~2 ^
  --zip-file fileb://%CONTAINER_PROJECT_DIR%/.build/%~1.zip ^
  --query FunctionArn ^
  --output text
exit /b %errorlevel%
