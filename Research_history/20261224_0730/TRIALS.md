# 07:30 rejected/unfinished research trials
- clock_backbone: four top clock backbones and 18 output leaves changed. Global 2600 MHz setup -15.222768 ps, hold -18.957142 ps, TNS -296.123840 ps. Detailed routing deliberately stopped at iteration 0, 60% / 314 markers; not a complete route or accepted result.
- fpga_free_result: RTL and mapped register values, 20k-cycle protocol miter, reset and invalid-op tests passed; strict 200 MHz routing failed at 191.28 MHz.
- fpga_combined_shift_result: identical test scope passed; strict 200 MHz routing failed at 190.48 MHz.
Raw source, constraints, logs and available intermediate outputs retained; no accepted frequency change. Compiled simulation objects and duplicate stimulus are regenerated from existing scripts/evidence.
