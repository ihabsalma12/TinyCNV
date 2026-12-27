# Running the modified 32x32 design on Windows (second version)

You need only Vivado 2024.2 or later. No Python and no Linux: the weight files are already in `vivado\mem`.

**This is already done.** On 26 Dec this version was built in Vivado 2026.2: 200 MHz, 512 DSPs, correct answers, 3.691 W
with real images. Run the steps only to repeat the result. If a step fails, stop and send the log it names.

Unzip into a new short folder such as `C:\mod2`, not over an older version. Then open a Command Prompt:

    call "<Vivado install folder>\settings64.bat"
    cd /d C:\mod2\phase2\hw_reconfig

Don't click inside the black window while it runs: Windows can pause a program when text is selected. Press Esc if you did.

**1. Check before the long build.** The last line must be `VALIDATE_OK`. It must also print `DSP_OK`.

    vivado\validate.bat

**2. Build it.** It took about 1 hour on 26 Dec (i7-1255U, 32 GB of memory). It stops early if the DSP count is wrong.

    vivado\run_rc.bat 5.0

Look at `wns_ns` in the `RC_SUMMARY` line. If it is negative, run again with the period 5.0 - wns_ns, rounded up.
Example: wns_ns = -0.3 gives `vivado\run_rc.bat 5.3`. Only a run with wns_ns and whs_ns of 0 or more counts. Use the
period that passed in steps 3 and 4.

**3. Is the finished circuit still correct?** Slow. It prints a `PROGRESS` line every 500 cycles, up to about 6,900.

    vivado\validate.bat 5.0

**4. Power with real images.** Slower still, up to about 10,000 cycles.

    vivado\power.bat 5.0

Use the `POWER_SUMMARY` line only if `nets_matched` is high (close to 100%).

**5. Send back**
- every line starting with `VALIDATE`, `DSP_CHECK`, `RC_SUMMARY` or `POWER_SUMMARY`, including failed runs;
- all `.rpt` files from the `vivado\out_rc_...` folder (keep the large `.dcp` files, but don't send them).

**Optional, for the Track C comparison:** the same design without DSP packing, at the same period:
`vivado\run_rc.bat 5.0 8 1` (one DSP per PE) or `vivado\run_rc.bat 5.0 8 0` (LUT multipliers).
