@echo off
setlocal
title TUF AutoSolver (Gemini CLI + BrowserMCP)

cd /d "%~dp0"

if not exist "prompt.txt" (
    echo [ERROR] prompt.txt not found in "%~dp0".
    echo Make sure prompt.txt is in the same folder as run.bat.
    pause
    exit /b 1
)

where gemini >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Gemini CLI ^(gemini^) was not found on your PATH.
    echo Please run setup.ps1 first, then try again.
    pause
    exit /b 1
)

echo =====================================================
echo   TUF AutoSolver - Gemini CLI + BrowserMCP
echo =====================================================
echo Before continuing, make sure you have:
echo   1. Opened your takeUforward problem tab in Chrome
echo   2. Clicked BrowserMCP extension icon -^> Connect
echo.
echo Launching Gemini CLI interactively with prompt.txt...
echo ^(Approve tool prompts if asked. Gemini will STOP before Submit.^)
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = [IO.File]::ReadAllText((Join-Path $PWD 'prompt.txt'), [Text.Encoding]::UTF8); $q = [string][char]34; $p = $p.Replace($q, '\' + $q); & gemini -i $p"

echo.
echo Gemini CLI session finished (exit code: %ERRORLEVEL%).
echo Review the typed code in your editor and click Submit manually.
pause
endlocal
