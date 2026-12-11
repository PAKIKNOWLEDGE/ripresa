@echo off
rem Builds launcher\Ripresa.exe with the MSVC toolchain (x64, static CRT).
rem Requires Visual Studio Build Tools; vcvars64.bat is located automatically.
setlocal

set "HERE=%~dp0"
set "VSROOT=%ProgramFiles(x86)%\Microsoft Visual Studio\18\BuildTools"
if not exist "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" set "VSROOT=%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools"
if not exist "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" (
  echo build-launcher: no MSVC build tools found
  exit /b 1
)

call "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
if errorlevel 1 (
  echo build-launcher: vcvars64.bat failed
  exit /b 1
)

pushd "%HERE%"
if not exist obj mkdir obj
rc /nologo /fo obj\Ripresa.res Ripresa.rc
if errorlevel 1 (
  echo build-launcher: resource compile failed
  exit /b 1
)

cl.exe /nologo /std:c++17 /EHsc /O2 /MT /W3 /Fe:Ripresa.exe /Fo:obj\ Ripresa.cpp obj\Ripresa.res ^
  /link /SUBSYSTEM:WINDOWS /ENTRY:wWinMainCRTStartup user32.lib shell32.lib
set "RC=%ERRORLEVEL%"
popd

if not "%RC%"=="0" (
  echo build-launcher: compile failed rc=%RC%
  exit /b %RC%
)

echo build-launcher: %HERE%Ripresa.exe
exit /b 0
