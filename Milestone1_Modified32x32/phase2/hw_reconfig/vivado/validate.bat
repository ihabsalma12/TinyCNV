@echo off
rem Are the answers correct? Uses Vivado's own simulator. No Python needed.
rem     vivado\validate.bat          checks the design before the long build
rem     vivado\validate.bat 5.0      checks the finished circuit built by  vivado\run_rc.bat 5.0
rem The last line must be VALIDATE_OK.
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
if not "%PERIOD%"=="" goto netlist

echo == 1 of 3: does Vivado accept the code? Log: vivado\check_elab.log
call vivado -mode batch -nojournal -log vivado\check_elab.log -source vivado\check_elab.tcl -tclargs vivado/mem > nul
findstr /b /c:"ELAB_OK" vivado\check_elab.log
if errorlevel 1 (
  findstr /b /c:"ERROR" vivado\check_elab.log
  echo VALIDATE_FAILED: send vivado\check_elab.log
  exit /b 1
)
echo == 2 of 3: does a pair of calculators use one DSP? Log: vivado\check_dsp.log
call vivado -mode batch -nojournal -log vivado\check_dsp.log -source vivado\check_dsp.tcl > nul
findstr /b /c:"DSP_CHECK" /c:"ERROR" vivado\check_dsp.log
findstr /b /c:"DSP_OK" vivado\check_dsp.log
if errorlevel 1 (
  echo VALIDATE_FAILED: do not start the long build. Send vivado\check_dsp.log
  exit /b 1
)
echo == 3 of 3: are the answers correct? This takes several minutes. Log: vivado\validate.log
set LOG=vivado\validate.log
call vivado -mode batch -nojournal -log %LOG% -source vivado\validate.tcl -tclargs vivado/mem > nul
goto result

:netlist
set LOG=vivado\validate_T%PERIOD%.log
echo == is the finished %PERIOD% ns circuit still correct? This is slow. PROGRESS lines show that it is running. Log: %LOG%
call vivado -mode batch -nojournal -log %LOG% -source vivado\validate.tcl -tclargs vivado/mem vivado/out_rc_xczu9eg-ffvb1156-2-e_K4_M2_T%PERIOD%

:result
findstr /b /c:"RESULT" /c:"STAGE3" /c:"AXIS" /c:"VALIDATE " /c:"ERROR" %LOG%
findstr /b /c:"VALIDATE_OK" %LOG%
if errorlevel 1 (
  echo VALIDATE_FAILED: send %LOG%
  exit /b 1
)
endlocal
