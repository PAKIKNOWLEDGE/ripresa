@echo off
rem Assembles a playable Ripresa build outside the source tree.
rem
rem   build-play.bat [play-dir]
rem
rem Defaults:
rem   play dir   : %RIPERSA_PLAY% or <repo>\..\ripresa-play
rem   LÖVE 12    : %RIPERSA_LOVE12% or <repo>\..\ripresa-runtime-love12
rem   fallback   : %RIPERSA_RUNTIME% or <repo>\..\gucci-src\reference\0.3-alpha3\extracted\build
rem
rem The runtime directory provides the LÖVE binaries, which cannot be
rem regenerated from this repository. RIPERSA_LOVE12 is a flat directory
rem containing love.exe, lovec.exe and every DLL (LÖVE 12 + game libraries).
setlocal enabledelayedexpansion

set "REPO=%~dp0.."
for %%I in ("%REPO%") do set "REPO=%%~fI"

set "PLAY=%~1"
if not defined PLAY set "PLAY=%RIPERSA_PLAY%"
if not defined PLAY set "PLAY=%REPO%\..\ripresa-play"
for %%I in ("%PLAY%") do set "PLAY=%%~fI"

set "LOVE12=%RIPERSA_LOVE12%"
if not defined LOVE12 set "LOVE12=%REPO%\..\ripresa-runtime-love12"
for %%I in ("%LOVE12%") do set "LOVE12=%%~fI"

set "RUNTIME=%RIPERSA_RUNTIME%"
if not defined RUNTIME set "RUNTIME=%REPO%\..\gucci-src\reference\0.3-alpha3\extracted\build"
for %%I in ("%RUNTIME%") do set "RUNTIME=%%~fI"

set "SEVENZIP=7z"
if exist "%REPO%\tools\7z.exe" set "SEVENZIP=%REPO%\tools\7z.exe"

set "USE_LOVE12=0"
if exist "%LOVE12%\love.exe" set "USE_LOVE12=1"

echo === Ripresa build ===
echo   repo    : %REPO%
echo   play    : %PLAY%
if "%USE_LOVE12%"=="1" (
  echo   runtime : %LOVE12% ^(LOVE 12^)
) else (
  echo   runtime : %RUNTIME% ^(upstream 11.5^)
)
echo:

if "%USE_LOVE12%"=="0" (
  if not exist "%RUNTIME%\bin\win64\love.exe" (
    echo build-play: no LÖVE 12 runtime at "%LOVE12%\love.exe"
    echo build-play: and no upstream runtime at "%RUNTIME%\bin\win64\love.exe"
    exit /b 1
  )
)

rem --- launcher -----------------------------------------------------------
if not exist "%REPO%\launcher\Ripresa.exe" (
  echo -- building launcher
  call "%REPO%\launcher\build-launcher.bat"
  if errorlevel 1 exit /b 1
)
if not exist "%REPO%\launcher\Ripresa.exe" (
  echo build-play: launcher\Ripresa.exe missing
  exit /b 1
)

rem --- assemble -----------------------------------------------------------
echo -- assembling play directory
if not exist "%PLAY%" mkdir "%PLAY%"
if not exist "%PLAY%" (
  echo build-play: cannot create "%PLAY%"
  exit /b 1
)

rem userdata is the player's data: charts, scores, settings, skins.
rem The build NEVER deletes or overwrites it; it only fills in what is missing.
if not exist "%PLAY%\userdata" (
  echo    first build: creating userdata from the template
  robocopy "%REPO%\userdata-template" "%PLAY%\userdata" /E /NFL /NDL /NJH /NJS /NP >nul
  if errorlevel 8 (
    echo build-play: copying the userdata template failed
    exit /b 1
  )
)
echo    userdata preserved as-is

if "%USE_LOVE12%"=="1" (
  rem the bin tree is code only: drop stale DLLs from a previous runtime
  if exist "%PLAY%\bin" rmdir /s /q "%PLAY%\bin"
  if exist "%PLAY%\conf.lua" del /q "%PLAY%\conf.lua"
  robocopy "%LOVE12%" "%PLAY%\bin\win64" /E /IS /NFL /NDL /NJH /NJS /NP >nul
  if errorlevel 8 (
    echo build-play: copying the LOVE 12 runtime failed
    exit /b 1
  )
  echo    runtime refreshed ^(LOVE 12^)
) else (
  robocopy "%RUNTIME%\bin" "%PLAY%\bin" /E /IS /NFL /NDL /NJH /NJS /NP >nul
  if errorlevel 8 (
    echo build-play: copying the LOVE runtime failed
    exit /b 1
  )
  copy /y "%RUNTIME%\conf.lua" "%PLAY%\conf.lua" >nul
  if errorlevel 1 (
    echo build-play: copying conf.lua failed
    exit /b 1
  )
  echo    runtime refreshed ^(upstream 11.5^)
)

copy /y "%REPO%\launcher\Ripresa.exe" "%PLAY%\Ripresa.exe" >nul
if errorlevel 1 (
  echo build-play: copying the launcher failed
  exit /b 1
)
echo    launcher refreshed

rem --- pack ---------------------------------------------------------------
echo -- packing game.love
rem archives are deleted first: 7z "a" would otherwise keep stale entries
if exist "%PLAY%\game.love" del /q "%PLAY%\game.love"
pushd "%REPO%\engine"
"%SEVENZIP%" a -tzip -y "%PLAY%\game.love" . >nul
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" (
  echo build-play: failed to pack game.love
  exit /b %RC%
)

echo -- packing osuUI.zip
if exist "%PLAY%\userdata\pkg\osuUI.zip" del /q "%PLAY%\userdata\pkg\osuUI.zip"
if not exist "%PLAY%\userdata\pkg" mkdir "%PLAY%\userdata\pkg"
pushd "%REPO%\packages"
"%SEVENZIP%" a -tzip -y "%PLAY%\userdata\pkg\osuUI.zip" osu_ui >nul
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" (
  echo build-play: failed to pack osuUI.zip
  exit /b %RC%
)

echo:
echo done: %PLAY%
echo start the game with "%PLAY%\Ripresa.exe"
echo (add --console for a console window with logs)
exit /b 0
