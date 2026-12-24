# RISC-V | ASIC vs FPGA — open-source timing research

**Independent educational RV32I subset**, authored for Advanced Digital ASIC Design. The project compares timing optimization in open-source ASIC physical design and FPGA implementation. It is not the unavailable original proprietary course RTL, full ISA certification, fabricated silicon, measured board hardware, or foundry signoff.

## Verified report snapshot (24 December 2026)

| Implementation | Native tool result | Scope |
|---|---:|---|
| Nangate45 ASIC | 2.067 GHz | Post-route extracted TT; setup/hold positive, native DRC/electrical checks clean. Separate 2.011 GHz filled no-marker educational GDS experiment. |
| Predictive ASAP7 ASIC | **2.536 GHz** (route-preserving CTS dummy ECO) | Fixed I/O and pins; seven output-disconnected CTS dummy cells removed; 172 ports and remaining 8793 placements unchanged, GDS top route polygon XOR empty. Setup +0.020928 ps, hold +3.084671 ps, TNS 0; 2.537 GHz fails. Independent ECO/RCX replay exact, inherited DRT0, supplemental/electrical zero, mapped simulation PASS. Not full foundry signoff. |
| XC7Z020CLG400-1 FPGA | **196.5022583 MHz** | Strict 196.001556 MHz constraint passes, seed 2/timing weight 45; independent FASM/SDF/routed JSON/report exact; 4,435/4,435 internal timing points. No board measurement. |

The earlier fresh 2.477 GHz ASAP7 design adds DECODE and isolated READY output, with 32 PC output flip-flops; the 2.500 GHz ECO preserves its routing and logic. Both final ECO mapped simulations pass 1,563 retirements, 50,016 architectural values, and 17,628 cycles. 92 Liberty/LEF/GDS signal-geometry pairs match except threshold implants; targeted VT.AUX.2 overlap zero. No full GDS rule deck or independently rebuilt full PnR claimed. The FPGA captures inputs speculatively within FETCH/MEM while preserving accepted-handshake transitions; mapped state and 20,000-cycle randomized miter pass, with native SDF critical route arcs totaling 4.239 ns and total path 5.089 ns.

FPGA -3 speed-grade experiment and historical alternatives are distinct investigations, not same-grade improvement claims. All accepted FPGA/ASIC comparisons keep the explicit original constraints and disclose the technology, scope, and verification limits. See the study notes for the complete chronology and commands.

## Report and evidence

- [Five-page report (PDF)](docs/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf): student ID removed; image and report content otherwise preserved.
- [Publication manifest](docs/PUBLICATION_MANIFEST.tsv): explicit archive path, source SHA-256, published path and SHA-256 or omission reason for every original file.
- [Native screenshots](Figures/): actual tool captures; original PNG bytes retained.
- [Latest ASAP7 2.536 GHz CTS dummy-load ECO](ASIC/asap7_dummy_load_2536/) and [independent replay](Verification/asap7_dummy_load_2536_replay/).
- [Prior ASAP7 2.532 GHz hold-margin ECO](ASIC/asap7_hold_margin_2532/) and [independent replay](Verification/asap7_hold_margin_2532_replay/).
- [Prior ASAP7 2.532 GHz clock-leaf ECO](ASIC/asap7_leaf_rebalance_2532/) and [independent reroute](Verification/asap7_leaf_rebalance_2532_replay/); [FPGA 196 evidence](FPGA/spec_capture/native196/).
- [Prior ASAP7 2.500 GHz route-preserving ECO](ASIC/asap7_route_preserving_2500/) and [independent ECO reconstruction](Verification/asap7_route_preserving_2500_replay/); [prior 2.490 GHz ECO](ASIC/asap7_route_preserving_2490/); [2.477 GHz full fresh route](ASIC/asap7_fresh_readyclone_2477/).
- [FPGA strict-195 native/replay evidence](FPGA/spec_capture/); earlier [strict-190 verification](FPGA/strict190/).

Published: 4,003 of 5,544 logical archive paths, plus this README and public manifest. 1,541 omissions are documented; all raw data kept in complete private archive.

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

## Current full data archive — actual SS 2243 MHz; nominal 2536 MHz unchanged

496,863,959 bytes; SHA-256 `35e963fa2e5c298870a4d3da17889704dda6cb02f35a0342527b606e1cfa673c`; 5,543 SHA-256 entries. All original evidence retained with exact reference-dictionary and screenshot restoration.

24 further exact same-family VT swaps on the prior 2235 MHz companion preserve signal geometry. Nominal TT 2.536 GHz (+0.004066 ps setup, +3.071529 ps hold) and artificial ±2% early/late 2.517 GHz (+0.094300/+0.676556 ps) both pass. Actual official SS Liberty (0.63 V, 100°C) **2.243 GHz** passes +0.196065 ps setup and +10.657531 ps hold, TNS0; 2.244 fails setup -0.002665 ps. Actual FF at2243 hold remains -10.342699 ps, 268 negative endpoints, aggregate rounded negative endpoint slack worsens -911.265037 to -947.028567 ps. Earlier 2206 companion retains better count 267. Same nominal RC, no full MCMM or fabricated silicon. 8793 instances/145 types bound, independent ODB/DEF/V exact and SPEF DATE only, 50,016 architectural values PASS twice. Supplemental/electrical checks clean, DRT0 inherited, GDS top XOR zero and scoped VT.AUX.2 zero, 98 Liberty/LEF/GDS model contracts. Targeted 101-buffer AP-free hold-repair trial pre-route mapped PASS but DRT stuck with 23 markers and timed out; not accepted. FPGA unchanged at 196.502 MHz.

[Latest SS companion](ASIC/asap7_corner_2243/), [independent evidence](Verification/20261224_1200_asap7_corner2243_Evidence.json), [new trials](Research_history/20261224_1200/TRIALS.md). Restore exact private archive with Scripts/restore_duplicate_evidence.py, GNU gzip 1.13, zstd and exact PNG recipe before verifying all SHA-256 entries.
