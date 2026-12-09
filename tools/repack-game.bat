@echo off
setlocal
rem Repack engine/ -> dist/game.love
rem Prefers a bundled tools\7z.exe, falls back to 7z on PATH.

set "ROOT=%~dp0.."
set "SEVENZIP=%~dp07z.exe"
if not exist "%SEVENZIP%" set "SEVENZIP=7z"

if not exist "%ROOT%\dist" mkdir "%ROOT%\dist"
rem 7z "a" updates an existing archive and would keep stale entries.
if exist "%ROOT%\dist\game.love" del /q "%ROOT%\dist\game.love"

pushd "%ROOT%\engine"
"%SEVENZIP%" a -tzip -y "%ROOT%\dist\game.love" .
set "RC=%ERRORLEVEL%"
popd

if not "%RC%"=="0" (
  echo repack-game: FAILED rc=%RC%
  exit /b %RC%
)
echo repack-game: dist\game.love written
exit /b 0
