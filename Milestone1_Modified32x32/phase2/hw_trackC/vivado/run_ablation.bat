@echo off
rem Track C ablation on Windows: the 8x8 output-stationary baseline on xczu9eg-ffvb1156-2-e, 4 builds:
rem DSP packing 0/1 x zero-gating 0/1, all at one clock period.
rem     call "<Vivado install folder>\settings64.bat"
rem     cd /d <path to>\phase2\hw_trackC
rem     vivado\run_ablation.bat 5.0
rem Uses the memory files already packed in mem\ (made on the Mac by scripts/pack_mem.py).
rem Prints the TRACKC_SUMMARY lines and saves them to vivado\summary_ablation_T<period>.txt.
setlocal
cd /d "%~dp0.."
set PERIOD=%~1
if "%PERIOD%"=="" set PERIOD=5.0
where vivado >nul 2>nul
if errorlevel 1 (
  echo vivado not found. First call settings64.bat from the Vivado install folder in this Command Prompt.
  exit /b 1
)
if not exist mem\wbank0.mem (
  echo mem\ has no packed memory files. Pack them on the Mac: python3 scripts/pack_mem.py --export ../export --out mem
  exit /b 1
)
if exist vivado\summary_ablation_T%PERIOD%.txt del vivado\summary_ablation_T%PERIOD%.txt
for %%P in (0 1) do (
  for %%Z in (0 1) do (
    echo == build DSP_PACK=%%P ZERO_GATE=%%Z at %PERIOD% ns, log: vivado\vivado_P%%P_ZG%%Z.log
    call vivado -mode batch -nojournal -log vivado\vivado_P%%P_ZG%%Z.log -source vivado\run_vivado.tcl -tclargs %%P %%Z %PERIOD%
    findstr /b /c:"TRACKC_SUMMARY" vivado\vivado_P%%P_ZG%%Z.log >> vivado\summary_ablation_T%PERIOD%.txt
  )
)
echo.
echo == summary (also in vivado\summary_ablation_T%PERIOD%.txt):
type vivado\summary_ablation_T%PERIOD%.txt
endlocal
