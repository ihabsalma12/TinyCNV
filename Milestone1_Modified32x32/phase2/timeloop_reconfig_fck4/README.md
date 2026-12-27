# Timeloop: FC layers of the modified 32x32 design (4 inputs per cycle)

The saved study `../timeloop_reconfig` models 1 FC input per cycle. The modified RTL (`FCK = 4`) takes 4, so FC1 uses 64 x 4 = 256 MAC units and FC2 uses 10 x 4 = 40. Only these two layers were run again; the conv hardware is unchanged. Results: `results.md`.

    python3 make_configs.py && bash run_all.sh && python3 analyse.py     # about 25 s, Timeloop v3.0.3

* Energies, GLB, RF, word size and mapper settings are those of `../timeloop_reconfig`. Only the spatial factors and the logical mesh width change.
* Two unchanged runs (`repro_*`) give the saved results again.
* Timeloop gives every MAC unit its own accumulator. The RTL sums 4 products first and uses one accumulator per output, so real FC register energy should be lower than modelled.
* The FC unit is separate from the 1,024-PE array (1,280 multipliers in all), so do not divide by 1,024 PEs to get a whole-network utilisation.
* Not modelled: loading, drain, pipeline flushes, wires, control and clock speed. RTL: 3,313 cycles against 3,008 here.
