@echo off
rem Run the locally assembled build. dist\ is the runtime directory;
rem it is gitignored and must be assembled from the release build.
if not exist "%~dp0dist\game-win64.bat" (
  echo run: dist\game-win64.bat missing
  echo run: populate dist\ from the 0.3-alpha3 release build, then tools\repack-game.bat
  exit /b 1
)
cd /d "%~dp0dist"
call game-win64.bat
