# RISC-V | ASIC vs FPGA — open-source timing research

**Independent educational RV32I subset**, authored for Advanced Digital ASIC Design. The project compares timing optimization in open-source ASIC physical design and FPGA implementation. It is not the unavailable original proprietary course RTL, full ISA certification, fabricated silicon, measured board hardware, or foundry signoff.

## Verified report snapshot (24 December 2026)

| Implementation | Native tool result | Scope |
|---|---:|---|
| Nangate45 ASIC | 2.067 GHz | Post-route extracted TT; setup/hold positive, native DRC/electrical checks clean. Separate 2.011 GHz filled no-marker educational GDS experiment. |
| Predictive ASAP7 ASIC | **2.538 GHz** (fresh detailed-route clock margin ECO) | Two additional clock-leaf drive changes; all 172 pins and 8793 terminal maps retained. Setup +0.078743 ps, hold +3.384765 ps, TNS0; 2.539 fails. Independent fresh DRT zero, exact ODB/DEF/V and SPEF DATE only. SS 2.281 GHz, scalar stress 2.520 GHz; FF hold open. No full foundry signoff. |
| XC7Z020CLG400-1 FPGA | **196.5022583 MHz** | Strict 196.001556 MHz constraint passes, seed 2/timing weight 45; independent FASM/SDF/routed JSON/report exact; 4,435/4,435 internal timing points. No board measurement. |

The earlier fresh 2.477 GHz ASAP7 design adds DECODE and isolated READY output, with 32 PC output flip-flops; the 2.500 GHz ECO preserves its routing and logic. Both final ECO mapped simulations pass 1,563 retirements, 50,016 architectural values, and 17,628 cycles. 92 Liberty/LEF/GDS signal-geometry pairs match except threshold implants; targeted VT.AUX.2 overlap zero. No full GDS rule deck or independently rebuilt full PnR claimed. The FPGA captures inputs speculatively within FETCH/MEM while preserving accepted-handshake transitions; mapped state and 20,000-cycle randomized miter pass, with native SDF critical route arcs totaling 4.239 ns and total path 5.089 ns.

FPGA -3 speed-grade experiment and historical alternatives are distinct investigations, not same-grade improvement claims. All accepted FPGA/ASIC comparisons keep the explicit original constraints and disclose the technology, scope, and verification limits. See the study notes for the complete chronology and commands.

## Report and evidence

- [Five-page report (PDF)](docs/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf): student ID removed; image and report content otherwise preserved.
- [Publication manifest](docs/PUBLICATION_MANIFEST.tsv): explicit archive path, source SHA-256, published path and SHA-256 or omission reason for every original file.
- [Native screenshots](Figures/): actual tool captures; original PNG bytes retained.
- [Separate fresh 12-buffer hold companion](ASIC/asap7_hold12_2538/) and [independent replay](Verification/asap7_hold12_2538_replay/).
- [Latest ASAP7 2.538 GHz fresh clock margin ECO](ASIC/asap7_margin_resize_2538/) and [independent replay](Verification/asap7_margin_resize_2538_replay/).
- [Prior ASAP7 2.536 GHz CTS dummy-load ECO](ASIC/asap7_dummy_load_2536/) and [independent replay](Verification/asap7_dummy_load_2536_replay/).
- [Prior ASAP7 2.532 GHz hold-margin ECO](ASIC/asap7_hold_margin_2532/) and [independent replay](Verification/asap7_hold_margin_2532_replay/).
- [Prior ASAP7 2.532 GHz clock-leaf ECO](ASIC/asap7_leaf_rebalance_2532/) and [independent reroute](Verification/asap7_leaf_rebalance_2532_replay/); [FPGA 196 evidence](FPGA/spec_capture/native196/).
- [Prior ASAP7 2.500 GHz route-preserving ECO](ASIC/asap7_route_preserving_2500/) and [independent ECO reconstruction](Verification/asap7_route_preserving_2500_replay/); [prior 2.490 GHz ECO](ASIC/asap7_route_preserving_2490/); [2.477 GHz full fresh route](ASIC/asap7_fresh_readyclone_2477/).
- [FPGA strict-195 native/replay evidence](FPGA/spec_capture/); earlier [strict-190 verification](FPGA/strict190/).

Published: 4,971 of 6,849 logical archive paths, plus this README and public manifest. 1,878 omissions are documented; all raw data kept in complete private archive.

## Browse the project

- `RTL/`: selected independently authored cores and FPGA wrapper.
- `Constraints/`: timing and pin constraints.
- `tests/`: directed functional, program, randomized vector and mapped testbench source.
- `Scripts/`: reproducibility and verification scripts, report-generation code.
- `ASIC/`, `FPGA/`, `Verification/`: selected native run scripts and audit evidence.
- `Research_history/`: earlier RTL variants, experimental scripts and results. Historical or rejected trials are not accepted Fmax claims.
- `docs/ARCHIVE_NOTES.md`: technical notes from the full data package, including exact commands, architecture, native tool requirements and evidence scopes. The source workspace used relative and some original environment paths; use the instructions as a reproducibility guide.

## Toolchain and reproduction

Tools used: OpenROAD/OpenSTA/OpenRCX (v2.0-17598-ga008522d8), Yosys (0.72+34 f91aacab1 for the FPGA synthesis), openXC7 nextpnr-xilinx (8f0c4902), Icarus Verilog/vvp, KLayout (educational decks). Install official tools and matching technology files/database separately:

- https://github.com/The-OpenROAD-Project/OpenROAD
- https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts (Nangate45/FreePDK45 and predictive ASAP7 platforms)
- https://github.com/YosysHQ/yosys
- https://github.com/openXC7/nextpnr-xilinx
- https://github.com/steveicarus/iverilog

The `Scripts/verify_package.py` and native replay shell scripts expect the **original complete private data archive**, exact routed databases/netlists and official platform files. This public source release intentionally does not imply those omitted files are present. The complete archive's manifest and detailed instructions remain with the project owner. Re-run-from-source results may depend on installation and precise versions, seeds and native platform configuration.

## Current full data archive — TT2538 / actual SS2281 / targeted FF hold repair

517,133,361 bytes; SHA-256 `76b90e3ddb2195590e4b03ec5a71e00ff52397a452fef9b1412e5cd21b22dc45`; 6,848 logical SHA-256 entries. All original evidence retained.

The accepted prior fresh clock margin route remains the peak TT2.538 GHz, SS2.281 GHz, artificial ±2% stress2.520 GHz. A **separate fresh targeted 12-D-buffer companion** retains TT2.538 GHz setup +0.063741 ps/hold +4.686821 ps, TNS0 and SS2.281 GHz +0.034042/+11.499482 ps TNS0. Next 2.539/2.282 GHz fail setup. FF worst hold -9.026627 ps with 253 negative endpoints vs prior −10.769205 ps/265, sum of rounded negative endpoint slacks -851.875703 ps vs −968.608604. FF hold remains open. Companion artificial ±2% stress peak 2.519 GHz; 2.520 fails by −0.000833 ps. Previous separate 2.520 route retained. No full MCMM, full foundry signoff/silicon.

Fresh detailed routing DRT47→0, independent native route ODB/DEF/V exact, SPEF DATE only; 12 exclusive single-pin noninverting buffers collapse to original 8793 instance maps, all 172 pin entries exact, one old cell moved, actual 8805/145 corner bindings; 99 Liberty/LEF/GDS cell geometry checks, zero direct/electrical/scoped VT.AUX.2 markers, 90 unloaded/zero partial, both mapped 1,563 retires and 50,016 register values, all recursive layer XOR empty.

FPGA accepted 196.5022583 MHz unchanged: 34-LUT conditional substitution and same-cycle branch-retime experiments mapped correctly but fail strict200 at 190.766876/188.857407 MHz respectively. These and nonphysical FF clock screens are archived as trials, not improvements.

[Peak route](ASIC/asap7_margin_resize_2538/), [new hold companion](ASIC/asap7_hold12_2538/), [evidence](Verification/20261224_1430_asap7_hold12_2538_Evidence.json), [trials](Research_history/20261224_1430/TRIALS.md). Exact original native PNG bytes reconstructed with pinned filtered-stream reference deltas. Restore before SHA checks.
