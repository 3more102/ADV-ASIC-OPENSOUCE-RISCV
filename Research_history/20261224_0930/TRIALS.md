# 09:30 Cairo engineering iteration, 24 December 2026

Accepted frequency unchanged: ASAP7 nominal TT 2536 MHz; XC7Z020-1 196.5022583 MHz. All same fixed interfaces and model qualification. No silicon/board or PVT signoff.

## Accepted design margin diagnostic (not a new peak)
Native OpenSTA reads the exact accepted 2536 MHz ODB and SPEF. Artificial scalar early/late cell + net derates: 0, 0.01, 0.05, 0.1, 0.5, 1, 2, 5 percent x 2536/2500/2450/2400 MHz (32 points). Original 200/80 ps I/O, 50 ps uncertainty and loads unchanged. Baseline setup +0.020928 ps, hold +3.084671 ps. At ±0.01% and 2536 MHz setup +0.001554 ps, hold +3.072709 ps (pass). At ±0.05% and 2536 MHz setup -0.127176 ps (fail). At ±1% and 2500 MHz setup +2.494727 ps, hold +1.425790 ps, setup TNS0 (pass). At ±2% even 2400 MHz hold -0.288852 ps (fail). The explicit derate sweep is a stress diagnostic only, not actual process-voltage-temperature corners, MCMM or fabricated silicon. Five-page report updated to distinguish nominal maximum and margin sensitivity. See asic_derate_sensitivity/sensitivity.json and original log.

## ASIC exploration
- 20 direct sibling-leaf same-size VT changes screened against accepted exact SPEF; each master restored and baseline setup/hold reproduced. Best setup with nonnegative hold at 2537 MHz remains -0.121708 ps, hold +0.502140 ps (leaf41). All fail setup; no physical acceptance. This is a sensitivity screen, not independently extracted ECO.
- 16 root-sibling/hold1/reset cone same-size VT changes screened. Best setup -0.134504 ps; no simultaneous setup/hold closure. Baseline TNS had tiny numerical drift (-0.293862 -> -0.293821 ps), setup/hold restored. Not native physical acceptance.
- Replayed the previous incremental two-FF leaf reassignment using detailed_route -no_pin_access. DRT 11 -> 0, then native output writer threw the same dbAccessPoint::addSegment assertion, exit134. No final ODB/SPEF or acceptance; zero intermediate markers do not count as a validated route.

## FPGA exploration
- Prior direct-WE LUTRAM trial seed2 strict197.005508 MHz: native192.381683 FAIL, same FASM/SDF bytes as prior strict200 route; complete 1997 FF and 640 RAM internal setup points, 1005 FF/1195 LUT including96 memory LUT.
- LUTRAM result-class predecode at FETCH removes a late opcode/function mux layer. Actual RTL 1563 retired/50016 values/12752 cycles, 20k-cycle protocol miter, 32 reset interruptions, 10 illegal cases PASS; mapped 100032 replica checks/50016 architectural PASS. Native174.611481 MHz FAIL strict200, 1012 FF/1180 LUT including96 RAM, complete 1988 FF and 640 RAM points.
- Speculative EXEC result register capture removes late memory-op gating, preserving store/load write-enable semantics. Same RTL, mapped and directed checks PASS. Native156.006241 MHz FAIL strict200; 1005 FF/1121 LUT including96 RAM; all 2013 FF/640 RAM internal timing points. Rejected for peak timing despite further LUT reduction.
- Reproduction commands supplied in reproduce_trials.sh. Accepted FPGA stays 196.5022583 MHz (strict196.001556 PASS, exact replay), not measured board clock.
