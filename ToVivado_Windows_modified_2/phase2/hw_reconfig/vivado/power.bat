@echo off
rem Power of the finished circuit with real images. Run it after  vivado\run_rc.bat 5.0  and  vivado\validate.bat 5.0
rem     vivado\power.bat 5.0          use the period of the build that passed
setlocal
cd /d "%~dp0.."
if not "%CD%"=="%CD: =%" (
  echo This folder path has a space in it. Move the phase2 folder to a short path such as C:\mod and try again.
  exit /b 1
)
where vivado >nul 2>nul
if errorlevel 1 (
  echo vivado not found. First call settings64.bat from the Vivado install folder in this Command Prompt.
  exit /b 1
)
set PERIOD=%~1
if "%PERIOD%"=="" set PERIOD=5.0
set LOG=vivado\power_T%PERIOD%.log
echo == power with real images, %PERIOD% ns build. This is slow. PROGRESS lines show that it is running. Log: %LOG%
call vivado -mode batch -nojournal -log %LOG% -source vivado\power.tcl -tclargs vivado/mem vivado/out_rc_xczu9eg-ffvb1156-2-e_K4_M2_T%PERIOD% %PERIOD%
echo.
findstr /b /c:"POWER_SUMMARY" /c:"ERROR" /c:"VALIDATE_FAILED" %LOG%
findstr /b /c:"POWER_SUMMARY" %LOG% > nul
if errorlevel 1 (
  echo POWER_FAILED: send %LOG%
  exit /b 1
)
endlocal
