@echo off
rem Run the locally assembled build. dist\ is the runtime directory;
rem it is gitignored and must be assembled from the release build.
rem Uses love.exe (GUI subsystem) so no console window is attached.
if not exist "%~dp0dist\bin\win64\love.exe" (
  echo run: dist\bin\win64\love.exe missing
  echo run: populate dist\ from the 0.3-alpha3 release build, then tools\repack-game.bat
  exit /b 1
)
cd /d "%~dp0dist"
set SDL_IME_SHOW_UI=1
start "" /high "bin\win64\love.exe" .
