@echo off
rem Debug launcher: keeps the console attached so stdout/stderr are visible.
if not exist "%~dp0dist\bin\win64\lovec.exe" (
  echo run-console: dist\bin\win64\lovec.exe missing
  echo run-console: populate dist\ from the 0.3-alpha3 release build first
  exit /b 1
)
cd /d "%~dp0dist"
start "" /high "bin\win64\lovec.exe" .
