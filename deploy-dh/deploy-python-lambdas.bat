@echo off
rem Uso: deploy-python-lambdas.bat [dev|staging|prod]   (por defecto: dev)
setlocal enabledelayedexpansion
call "%~dp0common.bat" %1 || exit /b 1

echo ===== Deploy Python Lambdas (%ENV%) =====

echo [1/3] thumbnail-from-img...
call :deploy_zip thumbnail-from-img generateThumbnailsFromImage-%ENV% || exit /b 1

echo [2/3] thumbnail-from-pdf...
call :deploy_zip thumbnail-from-pdf generateThumbnailsFromPdf-%ENV% || exit /b 1

echo [3/3] split-pdf...
call :deploy_zip split-pdf SET-%ENV%-splitPdfToImages || exit /b 1

echo.
echo ===== Done =====
endlocal
exit /b 0

rem %1 carpeta en lambdas-code-dh, %2 nombre de la funcion
:deploy_zip
if not exist "lambdas-code-dh\%~1\function.zip" (
    powershell Compress-Archive -Force -Path "lambdas-code-dh\%~1\index.py" -DestinationPath "lambdas-code-dh\%~1\function.zip"
)
%AWS_CLI% lambda update-function-code ^
  --function-name %~2 ^
  --zip-file fileb:///workspace/lambdas-code-dh/%~1/function.zip ^
  --query FunctionArn ^
  --output text
exit /b %errorlevel%
