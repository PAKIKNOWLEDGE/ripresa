@echo off
setlocal
rem Repack packages/osu_ui -> dist/userdata/pkg/osuUI.zip
rem Prefers a bundled tools\7z.exe, falls back to 7z on PATH.

set "ROOT=%~dp0.."
set "SEVENZIP=%~dp07z.exe"
if not exist "%SEVENZIP%" set "SEVENZIP=7z"

if not exist "%ROOT%\dist\userdata\pkg" mkdir "%ROOT%\dist\userdata\pkg"
rem 7z "a" updates an existing archive and would keep stale entries.
if exist "%ROOT%\dist\userdata\pkg\osuUI.zip" del /q "%ROOT%\dist\userdata\pkg\osuUI.zip"

pushd "%ROOT%\packages"
"%SEVENZIP%" a -tzip -y "%ROOT%\dist\userdata\pkg\osuUI.zip" osu_ui
set "RC=%ERRORLEVEL%"
popd

if not "%RC%"=="0" (
  echo repack-osu-ui: FAILED rc=%RC%
  exit /b %RC%
)
echo repack-osu-ui: dist\userdata\pkg\osuUI.zip written
exit /b 0
