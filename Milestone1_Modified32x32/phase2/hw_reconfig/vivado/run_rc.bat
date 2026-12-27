@echo off
rem Builds the modified 32x32 design on xczu9eg-ffvb1156-2-e (synth + place + route). No Python needed.
rem     vivado\run_rc.bat 5.0          (5.0 ns = 200 MHz target)
rem Optional: 2nd argument = threads (default 8); 3rd = multipliers: 2 packed DSPs (default), 1 one DSP each, 0 LUTs.
rem Prints the RC_SUMMARY line. If wns_ns is negative, run again with a longer period.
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
set THREADS=%~2
if "%THREADS%"=="" set THREADS=8
set MULT=%~3
if "%MULT%"=="" set MULT=2
set PART=xczu9eg-ffvb1156-2-e
set TAG=%PART%_K4_M%MULT%_T%PERIOD%
echo == Vivado synth + place + route at %PERIOD% ns. This can take a long time. Log: vivado\vivado_%TAG%.log
call vivado -mode batch -nojournal -log vivado\vivado_%TAG%.log -source vivado\rc_impl.tcl -tclargs vivado/mem %PERIOD% %THREADS% %PART% 4 %MULT%
echo.
echo == summary (also in vivado\summary_%TAG%.txt):
findstr /b /c:"RC_SUMMARY" vivado\vivado_%TAG%.log > vivado\summary_%TAG%.txt
if errorlevel 1 (
  findstr /b /c:"ERROR" vivado\vivado_%TAG%.log
  echo BUILD_FAILED: send vivado\vivado_%TAG%.log
  exit /b 1
)
type vivado\summary_%TAG%.txt
endlocal
