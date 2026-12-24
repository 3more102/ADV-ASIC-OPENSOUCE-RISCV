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

Published: 3,847 of 5,348 logical archive paths, plus this README and public manifest. 1,501 omissions are documented; all raw data kept in complete private archive.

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

## Current full data archive — actual SS 2235 MHz; nominal 2536 MHz unchanged

494,125,712 bytes; SHA-256 `96fd4b52faa0bab04bc7b80362eeb31a7f9adb80427bf2c7566fa5d10da8a8a0`; 5,347 SHA-256 entries, 339 reference deltas, 1,355 exact duplicates, nine DATE patches, 16 exact gzip and nine exact PNG reconstructions.

New companion: 42 additional exact same-family VT master swaps preserve signal geometry. Nominal TT 2.536 GHz (+0.004066 ps setup, +3.071529 ps hold), 2.537 fails. Artificial ±2% early/late stress still passes 2.517 GHz (+0.094300 ps setup, +0.676556 ps hold). Actual official pinned SS Liberty (0.63 V, 100°C) **2.235 GHz** passes setup +0.075384 ps, hold +10.657531 ps, TNS0; 2.236 fails setup. Prior SS 2.206 GHz (+1.3%). Actual FF (0.77 V, 0°C) hold remains -10.342699 ps, 268 negative endpoints versus prior 267; earlier 2206 companion retains better FF count. Same nominal RC, no full MCMM or silicon. All 8793 instances/144 types bound; independent ODB/DEF/V identical, SPEF DATE only; mapped 50,016 values PASS twice. Supplemental/electrical clean, DRT0 inherited, GDS top XOR zero and scoped VT.AUX.2 zero, 97 Liberty/LEF/GDS model contracts. FPGA unchanged at 196.502 MHz; three new RTL variants passed functional checks but failed strict 200. Joint-corner hold repair inserted 298 buffers; fresh routing attempts timed out/killed, no routed acceptance. Same official source dependency metadata; upstream 30 Liberty model inputs not embedded.

Nine native screenshot originals are compacted in the private archive via exact reference-delta filtered-stream reconstruction and original PNG chunk templates. Every original file SHA-256, byte length and PNG CRC is preserved; no visual edits. Five restore fixture tests passed and all nine native screenshots independently reconstructed byte-for-byte.

[Corner companion](ASIC/asap7_corner_2235/), [independent evidence](Verification/20261224_1130_asap7_corner2235_Evidence.json), [new trials](Research_history/20261224_1130/TRIALS.md). Restore exact private archive with Scripts/restore_duplicate_evidence.py, GNU gzip 1.13, zstd and exact PNG recipe before verifying all SHA-256 entries.
