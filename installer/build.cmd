@echo off
REM ============================================================
REM Spotify Smooth — сборка установщика SpotifySmooth_Setup.exe
REM Требуется Inno Setup 6 (https://jrsoftware.org/isinfo.php).
REM Если ISCC.exe не в PATH, укажите путь в переменной INNO.
REM ============================================================
setlocal

set ISCC=%INNO%
if "%ISCC%"=="" set ISCC=ISCC.exe
if "%ISCC%"=="ISCC.exe" if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set ISCC="%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if "%ISCC%"=="ISCC.exe" if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set ISCC="%ProgramFiles%\Inno Setup 6\ISCC.exe"

echo Компиляция установщика...
%ISCC% "%~dp0SpotifySmooth.iss"
if errorlevel 1 (
    echo.
    echo ОШИБКА: компиляция не удалась. Проверьте установку Inno Setup 6
    echo или задайте переменную INNO, например: set INNO="C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
    exit /b 1
)

echo.
echo Готово: %~dp0bin\SpotifySmooth_Setup.exe
echo Перед публикацией выполните tools\package.py ^(заполнение version.json + ZIP релиза^).
endlocal
