@echo off
setlocal
set ROOT=%~dp0
if "%ROOT:~-1%"=="\" set ROOT=%ROOT:~0,-1%
set DIST=%ROOT%\dist
if not defined LAZBUILD set LAZBUILD=C:\lazarus\lazbuild.exe
if not exist "%LAZBUILD%" for %%P in (lazbuild.exe) do set LAZBUILD=%%~$PATH:P
if not exist "%LAZBUILD%" (
  echo lazbuild.exe not found. set LAZBUILD env var or install Lazarus to C:\lazarus
  exit /b 1
)

if not exist "%DIST%" mkdir "%DIST%"
if not exist "%DIST%\driver" mkdir "%DIST%\driver"

echo [1/3] lazbuild -B debloatengine.lpi (full rebuild)
if exist "%DIST%\debloatengine.exe" del /f /q "%DIST%\debloatengine.exe"
"%LAZBUILD%" -B --quiet "%ROOT%\Debloat Engine\debloatengine.lpi"
if errorlevel 1 (
  echo build failed. aborting.
  exit /b 1
)

echo [2/3] staging lua + driver + icon into dist
if exist "%ROOT%\Debloat Engine\bin\lua53-64.dll" copy /y "%ROOT%\Debloat Engine\bin\lua53-64.dll" "%DIST%\lua53-64.dll" >nul
if exist "%ROOT%\DBKKernel\x64\Release\ntsysmgr64.sys" copy /y "%ROOT%\DBKKernel\x64\Release\ntsysmgr64.sys" "%DIST%\driver\ntsysmgr64.sys" >nul
if exist "%ROOT%\DBKKernel\ntsysmgr64.inf" copy /y "%ROOT%\DBKKernel\ntsysmgr64.inf" "%DIST%\driver\ntsysmgr64.inf" >nul
if exist "%ROOT%\DBKKernel\ntsysmgr32.inf" copy /y "%ROOT%\DBKKernel\ntsysmgr32.inf" "%DIST%\driver\ntsysmgr32.inf" >nul
echo [3/3] done. to upx pack run: "%DIST%\packer.bat"
dir /b "%DIST%"
endlocal
