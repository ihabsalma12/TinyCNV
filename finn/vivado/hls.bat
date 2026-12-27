@echo off
rem Step 1: run hls.tcl with the right program for this version.   Usage: hls.bat match
rem If it cannot find Vitis, set FINN_HLS to the full path of vitis-run.bat (or vitis_hls.bat in 2024.2) and run it again.
setlocal
cd /d "%~dp0"
if not "%~1"=="" set "FINN_OPTION=%~1"
if not defined FINN_OPTION set "FINN_OPTION=match"
if defined FINN_HLS goto found
set "VIV=%XILINX_VIVADO:/=\%"
if not defined XILINX_VIVADO set "VIV="
if not defined VIV for /f "delims=" %%i in ('where vivado.bat 2^>nul') do if not defined VIV set "VIV=%%~dpi.."
if not defined VIV goto path
for %%i in ("%VIV%") do set "VIV=%%~fi"
for %%i in ("%VIV%") do set "VER=%%~nxi"
rem 2025.1 and later: <root>\2026.2\Vivado and <root>\2026.2\Vitis
call :try "%VIV%\..\Vitis\bin\vitis-run.bat"
rem 2024.2: <root>\Vivado\2024.2, <root>\Vitis_HLS\2024.2 and <root>\Vitis\2024.2
call :try "%VIV%\..\..\Vitis_HLS\%VER%\bin\vitis_hls.bat"
call :try "%VIV%\..\..\Vitis\%VER%\bin\vitis-run.bat"
call :try "%VIV%\bin\vitis-run.bat"
if defined FINN_HLS goto found
:path
for %%p in (vitis-run.bat vitis_hls.bat) do if not defined FINN_HLS for /f "delims=" %%i in ('where %%p 2^>nul') do if not defined FINN_HLS set "FINN_HLS=%%i"
if defined FINN_HLS goto found
echo HLS_FAILED: Vitis was not found. Is it installed next to Vivado? See "If there is no Vitis HLS" in README.md
exit /b 1

:found
echo Using %FINN_HLS% for option %FINN_OPTION%
for %%i in ("%FINN_HLS%") do set "TOOL=%%~ni"
if /i "%TOOL%"=="vitis_hls" (call "%FINN_HLS%" -f hls.tcl) else (call "%FINN_HLS%" --mode hls --tcl hls.tcl)
exit /b %errorlevel%

:try
if not defined FINN_HLS if exist "%~1" set "FINN_HLS=%~f1"
exit /b 0
