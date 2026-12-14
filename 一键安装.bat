@echo off
setlocal
chcp 65001 >nul
set "SCRIPT_DIR=%~dp0"
set "TARGET_SCRIPT=%SCRIPT_DIR%scripts\install.ps1"

if not exist "%TARGET_SCRIPT%" (
    echo [ERROR] Cannot find install script: "%TARGET_SCRIPT%"
    set "EXIT_CODE=1"
    goto :FINISH
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TARGET_SCRIPT%" %*
set "EXIT_CODE=%ERRORLEVEL%"

:FINISH
if /i "%WORKBUDDY_NO_PAUSE%"=="1" exit /b %EXIT_CODE%
set "CMD_CLEAN=%cmdcmdline:"=%"
echo "%CMD_CLEAN%" | find /i " /c " >nul
if %ERRORLEVEL%==0 (
    echo.
    pause
)
exit /b %EXIT_CODE%
