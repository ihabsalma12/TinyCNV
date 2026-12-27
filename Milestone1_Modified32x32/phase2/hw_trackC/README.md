# Track C — FPGA DSP48E2 packing (2-in-1 MACC)

Spec Step 2.3, Track C: pack two independent 4-bit MACs into one DSP48E2 slice, with safe guard
bits and chain-length overflow management. This folder is a copy of `../hw` (the verified baseline)
plus the packed PE; one parameter switches between the two, so the ablation builds both from the
same sources.

## Status

| Step | What | Status | Evidence |
| --- | --- | --- | --- |
| C1 | Packed PE pair: two output channels share one 27×18 multiply | Done | `rtl/pe_pair.sv`, `rtl/pe_array_packed.sv` |
| C2 | Guard-bit / chain-length analysis from the real export | Done: K = 21, valid 18…23 | `scripts/guard_bits.py` |
| C3 | Unit test incl. worst cases, borrow edges, zeros, random chains, undersized-K negative test | Done: 415 chains, 111,733 MACs, 0 errors | `run_unit.sh`, `tb/tb_pe_pair.sv` |
| C4 | Full network, 16 real images, bit-exact, packed ± zero-gating and baseline ± zero-gating | Done: 4 × 16/16, 63,390 cycles each | `run_sim.sh` |
| C5 | Early DSP-mapping check (Yosys, not post-route) | Done: 1 DSP48E2 per pair | below |
| C6 | Vivado synth + place + route on xczu9eg, WNS ≥ 0, 4 builds | **Needs a Linux host with Vivado** | `vivado/run_ablation.sh` |
| C7 | Power with SAIF from post-route netlist simulation of real images | Scripts ready, run after C6; power testbench checked on the RTL (16/16 correct, both designs) | `vivado/run_power.sh`, `tb/tb_power.sv` |
| C8 | Ablation table and paper paragraph | After C6–C7 | — |

## How the packing works

In the output-stationary array the activation `a[j]` is shared down column j, and rows 2p and 2p+1
hold two output channels. Both products share `a`, so one multiply forms both:

```
(w_lo + w_hi · 2^K) · a  =  w_lo·a + (w_hi·a) · 2^K
P (48-bit) accumulates   L + H · 2^K     with  L = Σ w_lo·a,  H = Σ w_hi·a
```

* DSP48E2 mapping: `w_hi << K` on the A port, `w_lo` on the D port, the pre-adder forms A + D (so
  packing costs no LUTs), `{0, a}` on the 18-bit B port, the ALU accumulates P.
* Unpacking: `lo = sign-extend(P[K-1:0])`, `hi = (P >>> K) + (lo < 0)`. The `+ (lo < 0)` is the
  borrow: an arithmetic shift floors, so a negative low field takes 1 from the high field.
  Removing it makes the unit test fail at once (off-by-one on every chain with L < 0).
* Same ports and same timing as `pe_array.sv`: the FSM schedule is unchanged, so cycles are
  identical (63,390) and the gain is purely DSPs per MAC.
* Track A still applies: both MACs share `a`, so `a == 0` gates the whole DSP.

## Guard bits (chain-length overflow management)

The low field must hold the whole accumulation chain: `chain × max|w| × max(a) < 2^(K−1)`.
Computed from `params.json` of the real export (`python3 scripts/guard_bits.py --export ../export --k 21`):

| Layer | Chain | max\|w\| | max a | Worst \|L\| | Bits needed | Observed max | Headroom at K = 21 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Conv1 | 27 | 7 | 255 | 48,195 | 17 | 13,396 | 21.8× |
| Conv2 | 144 | 7 | 15 | 15,120 | 15 | 2,089 | 69.4× |
| Conv3 | 288 | 7 | 15 | 30,240 | 16 | 2,315 | 34.7× |
| FC1 | 1,024 | 7 | 15 | 107,520 | 18 | 1,904 | 9.8× |
| FC2 | 64 | 7 | 15 | 6,720 | 14 | 937 | 156.0× |

Valid K = 18 … 23: at least 18 for FC1's worst case, at most 23 so that `7 · 2^K` fits the 27-bit
A port (the high field needs ≤ 30 bits of the 48). K = 21 is the chosen value: 3 spare guard bits.
The unit test runs a K = 17 instance on FC1's worst case and checks that it fails.

## Results so far

| Build (16 real images) | Result | Cycles |
| --- | --- | ---: |
| Packed (`DSP_PACK=1`) | 16 / 16 pass, 0 mismatches | 63,390 |
| Packed + zero-gating | 16 / 16 pass, 0 mismatches | 63,390 |
| Baseline (`DSP_PACK=0`) | 16 / 16 pass, 0 mismatches | 63,390 |
| Baseline + zero-gating | 16 / 16 pass, 0 mismatches | 63,390 |

Zero-operand counters match the golden data in all builds; with gating, the PEs' own gate
signals equal the counted gated slots.

**Early mapping check (Yosys 0.33 `synth_xilinx -family xcup`, one MAC pair, logic cells only).**
This is not Vivado and not post-route; use it only to see that the packing maps as intended:

| Per two MACs | DSP48E2 | FF | LUT |
| --- | ---: | ---: | ---: |
| Baseline: 2 × `pe` | 2 | 64 | 128 |
| Packed: 1 × `pe_pair` | 1 | 48 | 101 |

Yosys kept the accumulators in fabric; Vivado may absorb them into the DSP's P register, which would
change the LUT/FF columns. The DSP column is the point: 64 → 32 for the 8×8 array, 2 MACs per DSP per
cycle instead of 1.

## Run

```bash
bash run_unit.sh                      # C3: packed pair unit test
./run_sim.sh ../export                # C4: packed, all golden images
PACK=0 ./run_sim.sh ../export         # baseline (one DSP per MAC)
ZG=1 ./run_sim.sh ../export           # add Track A gating
bash vivado/run_ablation.sh ../export 5.0   # C6 on a Vivado host; 5.0 ns is a starting target, adjust until WNS >= 0
bash vivado/run_power.sh 1 0 5.0            # C7 for one build (PACK, ZG, period of ITS routed run); repeat per build
```

## Power flow (C7)

`vivado/run_power.sh <PACK> <ZG> <period_ns> [NIMG] [export]` needs the routed checkpoint of that build
from C6, at the same clock period (SAIF toggle rates are per nanosecond). It:

1. writes the post-route functional netlist (`write_funcsim.tcl`), so SAIF net names match what
   `report_power` analyses;
2. simulates it in xsim with `tb/tb_power.sv` on NIMG real golden images (default 4; gate-level
   simulation is slow, use 16 if time allows), checks every predicted class, and dumps `activity.saif`;
3. runs `report_power` with that SAIF (`power_saif.tcl`) and prints total, dynamic and static power,
   Vivado's confidence level and the share of nets matched;
4. prints energy per image = power × window time ÷ NIMG. The window is about 66,469 cycles per image
   (63,390 inference + 3,072 image load + handshake), measured with the same testbench on the RTL.

`tb/tb_power.sv` uses only the top-level ports, so it runs on both the RTL (checked here with Verilator:
16/16 classes correct for packed and baseline) and the netlist (`-d NETLIST`). Report dynamic power
for the ablation (static power belongs to the whole ZU9EG device) and say how many images the SAIF covers.
`run_vivado.tcl` also writes `power_vectorless.rpt`; do not use it in the paper.

`rtl/pe.sv` here carries `(* use_dsp = "yes" *)`, so the baseline uses one DSP per MAC: the packed
design is compared with a 64-DSP baseline, not with LUT multipliers.

## What to report in the paper (after C6–C7)

DSP48E2 count (64 vs 32), MACs per DSP per cycle (1 vs 2), LUT/FF/BRAM, post-route Fmax at WNS ≥ 0,
latency = 63,390 × T_clk, SAIF power and energy per image, and the guard-bit table above.
If the packed build closes at a lower Fmax, say so: the gain per DSP is then 2 × Fmax_packed / Fmax_base.
