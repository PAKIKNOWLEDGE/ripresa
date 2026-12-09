@echo off
setlocal enabledelayedexpansion

rem Assembles a playable Ripresa build outside the source tree.
rem
rem   build-play.bat [play-dir]
rem
rem Play dir : %RIPERSA_PLAY%   or <repo>\..\ripresa-play
rem Runtime  : %RIPERSA_RUNTIME% or the cache resolved by tools\fetch-runtime.py
rem            (env RIPERSA_CACHE, default %LOCALAPPDATA%\Ripresa\runtime)
rem
rem The runtime is described and hash-verified by tools/runtime.json. If it is
rem not cached yet, fetch-runtime.py downloads the two pinned archives and
rem checks every file before the build copies anything.

set "REPO=%~dp0.."
for %%I in ("%REPO%") do set "REPO=%%~fI"

set "PLAY=%~1"
if not defined PLAY set "PLAY=%RIPERSA_PLAY%"
if not defined PLAY set "PLAY=%REPO%\..\ripresa-play"
for %%I in ("%PLAY%") do set "PLAY=%%~fI"

set "SEVENZIP=7z"
if exist "%REPO%\tools\7z.exe" set "SEVENZIP=%REPO%\tools\7z.exe"

rem --- runtime -------------------------------------------------------------
set "RUNTIME=%RIPERSA_RUNTIME%"
if not defined RUNTIME (
  for /f "delims=" %%I in ('python "%REPO%\tools\fetch-runtime.py" --ensure') do set "RUNTIME=%%I"
)
if not defined RUNTIME (
  echo build-play: no runtime available.
  echo   python tools\fetch-runtime.py
  exit /b 1
)
python "%REPO%\tools\fetch-runtime.py" --verify "%RUNTIME%" >nul 2>&1
if errorlevel 1 (
  echo build-play: runtime at "%RUNTIME%" does not match tools\runtime.json
  echo   python tools\fetch-runtime.py --verify "%RUNTIME%"
  exit /b 1
)

echo === Ripresa build ===
echo   repo    : %REPO%
echo   play    : %PLAY%
echo   runtime : %RUNTIME%

rem --- launcher ------------------------------------------------------------
if not exist "%REPO%\launcher\Ripresa.exe" (
  echo -- building launcher
  call "%REPO%\launcher\build-launcher.bat"
  if errorlevel 1 exit /b 1
)
if not exist "%REPO%\launcher\Ripresa.exe" (
  echo build-play: launcher\Ripresa.exe missing
  exit /b 1
)

rem --- assemble ------------------------------------------------------------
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

rem the bin tree is code only: drop stale DLLs from a previous runtime
if exist "%PLAY%\bin" rmdir /s /q "%PLAY%\bin"
if exist "%PLAY%\conf.lua" del /q "%PLAY%\conf.lua"
robocopy "%RUNTIME%" "%PLAY%\bin\win64" /E /IS /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  echo build-play: copying the runtime failed
  exit /b 1
)
echo    runtime refreshed

copy /y "%REPO%\launcher\Ripresa.exe" "%PLAY%\Ripresa.exe" >nul
if errorlevel 1 (
  echo build-play: copying the launcher failed
  exit /b 1
)
echo    launcher refreshed

rem --- pack ---------------------------------------------------------------
echo -- packing game.love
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
