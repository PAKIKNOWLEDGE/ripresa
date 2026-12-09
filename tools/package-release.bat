@echo off
setlocal enabledelayedexpansion

rem Builds a portable, ready-to-play archive from a clean staging directory.
rem
rem   package-release.bat [out-zip]
rem
rem Default output: <repo>\..\ripresa-win64.zip
rem The staging directory is always rebuilt from scratch and contains only the
rem runtime, the launcher, game.love, the UI package and userdata-template —
rem never anyone's charts, scores or settings.

set "REPO=%~dp0.."
for %%I in ("%REPO%") do set "REPO=%%~fI"
set "STAGE=%REPO%\..\ripresa-release"
set "OUT=%~1"
if not defined OUT set "OUT=%REPO%\..\ripresa-win64.zip"
for %%I in ("%OUT%") do set "OUT=%%~fI"

set "SEVENZIP=7z"
if exist "%REPO%\tools\7z.exe" set "SEVENZIP=%REPO%\tools\7z.exe"

if exist "%STAGE%\userdata\charts" (
  dir /b "%STAGE%\userdata\charts" 2>nul | findstr . >nul && (
    echo package-release: "%STAGE%\userdata\charts" contains files.
    echo package-release: refusing to delete what looks like player data.
    exit /b 1
  )
)

if exist "%STAGE%" rmdir /s /q "%STAGE%"
if exist "%OUT%" del /q "%OUT%"

call "%REPO%\tools\build-play.bat" "%STAGE%"
if errorlevel 1 exit /b 1

echo -- packing %OUT%
pushd "%STAGE%"
"%SEVENZIP%" a -tzip -y -mx=6 "%OUT%" . >nul
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" (
  echo package-release: packing failed
  exit /b %RC%
)

for %%I in ("%OUT%") do echo done: %%~fI ^(%%~zI bytes^)
echo this archive is self-contained: unzip anywhere and run Ripresa.exe
exit /b 0
