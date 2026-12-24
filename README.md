# RISC-V | ASIC vs FPGA — open-source timing research

**Independent educational RV32I subset**, authored for Advanced Digital ASIC Design. The project compares timing optimization in open-source ASIC physical design and FPGA implementation. It is not the unavailable original proprietary course RTL, full ISA certification, fabricated silicon, measured board hardware, or foundry signoff.

## Verified report snapshot (24 December 2026)

| Implementation | Native tool result | Scope |
|---|---:|---|
| Nangate45 ASIC | 2.067 GHz | Post-route extracted TT; setup/hold positive, native DRC/electrical checks clean. Separate 2.011 GHz filled no-marker educational GDS experiment. |
| Predictive ASAP7 ASIC | **2.522 GHz** (final M4 EOL repair) | Fixed I/O and pins; output FF locality, clock sizes, reset VT. Setup +0.136488 ps, hold +0.203754 ps, TNS 0; 2.523 GHz fails. Final independent repair route exact, native and supplemental DRC zero, mapped simulation PASS. Not full foundry signoff. |
| XC7Z020CLG400-1 FPGA | **196.5022583 MHz** | Strict 196.001556 MHz constraint passes, seed 2/timing weight 45; independent FASM/SDF/routed JSON/report exact; 4,435/4,435 internal timing points. No board measurement. |

The earlier fresh 2.477 GHz ASAP7 design adds DECODE and isolated READY output, with 32 PC output flip-flops; the 2.500 GHz ECO preserves its routing and logic. Both final ECO mapped simulations pass 1,563 retirements, 50,016 architectural values, and 17,628 cycles. 92 Liberty/LEF/GDS signal-geometry pairs match except threshold implants; targeted VT.AUX.2 overlap zero. No full GDS rule deck or independently rebuilt full PnR claimed. The FPGA captures inputs speculatively within FETCH/MEM while preserving accepted-handshake transitions; mapped state and 20,000-cycle randomized miter pass, with native SDF critical route arcs totaling 4.239 ns and total path 5.089 ns.

FPGA -3 speed-grade experiment and historical alternatives are distinct investigations, not same-grade improvement claims. All accepted FPGA/ASIC comparisons keep the explicit original constraints and disclose the technology, scope, and verification limits. See the study notes for the complete chronology and commands.

## Report and evidence

- [Five-page report (PDF)](docs/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf): student ID removed; image and report content otherwise preserved.
- [Publication manifest](docs/PUBLICATION_MANIFEST.tsv): explicit archive path, source SHA-256, published path and SHA-256 or omission reason for every original file.
- [Native screenshots](Figures/): actual tool captures; original PNG bytes retained.
- [Latest ASAP7 2.509 GHz output-locality route](ASIC/asap7_output_locality_2509/) and [independent reroute](Verification/asap7_output_locality_2509_replay/); [FPGA 196 evidence](FPGA/spec_capture/native196/).
- [Prior ASAP7 2.500 GHz route-preserving ECO](ASIC/asap7_route_preserving_2500/) and [independent ECO reconstruction](Verification/asap7_route_preserving_2500_replay/); [prior 2.490 GHz ECO](ASIC/asap7_route_preserving_2490/); [2.477 GHz full fresh route](ASIC/asap7_fresh_readyclone_2477/).
- [FPGA strict-195 native/replay evidence](FPGA/spec_capture/); earlier [strict-190 verification](FPGA/strict190/).

Published: 2,148 of 2,832 logical archive paths, plus this README and public manifest. 684 omissions are documented; all raw data kept in complete private archive.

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

## Current full data archive (2522 MHz)
501,076,810 bytes, SHA-256 4d57aaa1a1519500a842f33ed5837ba9c056cc18609dd1b12a6f9476915b8315; 2,831 logical SHA-256 entries, 562 raw payload members, 241 exact duplicates and eight exact SPEF DATE patches. Restore with python Scripts/restore_duplicate_evidence.py. The older archive metadata below is historical.

## Previous full data archive
511,484,788 bytes, SHA-256 `f2b86ce1507224607123350c9015c4490cda9237ab49be308130a655247042c2`; 2,514 logical SHA-256 entries, 485 raw payload members, 234 exact duplicate paths and two exact SPEF DATE patches. Restore with `python Scripts/restore_duplicate_evidence.py`. The older archive metadata below is historical.

## Compact evidence archive restoration (historical)

The complete private data ZIP is a separate lossless evidence package, updated to the 2.500 GHz ASIC route-preserving ECO and strict 195 MHz FPGA evidence. The verified archive is 509,011,952 bytes with SHA-256 `ce8810dcd7fe03662c80c5644152669b7b3658c2331b65215264d3b4c31fdb96`. After unzipping that complete package, from its root run:

```sh
python3 Scripts/restore_duplicate_evidence.py
sha256sum -c SHA256SUMS
```

The restoration script validates and expands 451 unique history/large-artifact members from three lossless tar.xz payloads, then restores 191 byte-identical duplicate destinations using exact SHA-256 identities. The compact archive was verified for CRC integrity, all 2,314 logical hashes, and actual missing-member and duplicate restoration. Accepted logs, source and screenshots are directly visible where not duplicate; all raw logical paths can be restored. The compressed payloads and omitted raw third-party/generated files are not published here; the archival map and publication manifest record their paths and hashes. The restoration command requires the full original package, not a GitHub checkout. Additional experimental history is preserved in the private archive and is not an accepted timing result.

## Publication boundary

This repository is a public project-source/evidence release, not a mirror of the entire full working extraction. The separate full data archive contains larger generated native ODB/SPEF/DEF/GDS/FASM/SDF files, historical archives, and externally sourced technology models. These are not redistributed here where size or redistribution rights are unclear; the manifest identifies the source path, hash and reason. Existing copyright notices in included files are retained. No default new code license is asserted without the author's selection. Only a student ID is redacted in the public report/source notes. Native numerical evidence is never changed or regenerated for presentation.

## Latest verified pin-locality and FPGA placement study

- [2.509 GHz ASIC evidence](Verification/20261224_0310_asap7_output_locality_2509_Evidence.json): 104 legal top-output pin reassignments, fixed I/O constraints and all inputs untouched. DRT 125→0 twice; extracted 2509 passes, 2510 fails; exact ODB/DEF/V and SPEF except DATE; scoped VT.AUX.2 zero, mapped 50,016 values pass twice. See `Scripts/replay_2509.sh` in the complete data package. No new placement/CTS/full signoff.
- [196.5023 MHz FPGA evidence](Verification/20261224_0310_fpga196_Evidence.json): strict 196 MHz passes, same mapped JSON, 2193 LUT/2243 FF, route-delay arcs 2311+815+1093+20 ps, 5.089 ns total. Exact independent native artifacts and 50,016 mapped values pass. `Scripts/replay_fpga196.sh` reproduces. No board measurement.

## Latest 2.517 GHz clock-leaf study
- [Native evidence](ASIC/asap7_clock_leaf_2517/) and [independent replay](Verification/asap7_clock_leaf_2517_replay/). [Acceptance JSON](Verification/20261224_0420_asap7_clock_leaf_2517_Evidence.json), [reproduction script](Scripts/replay_2517.sh), and same five-page PDF. 2.509 GHz is prior output-locality result; FPGA remains 196.50 MHz.

## Latest final EOL-closed 2.522 GHz study
- [Native](ASIC/asap7_eol_closed_2522/) and [independent final repair replay](Verification/asap7_eol_closed_2522_replay/). [Acceptance evidence](Verification/20261224_0535_asap7_eol_closed_2522_Evidence.json), [replay](Scripts/replay_2522_eol.sh), [verifier](Scripts/verify_2522_eol.py). Pre-repair candidate explicitly rejected due to four direct DRC markers. Final local repair clears them without pin, placement or netlist changes. FPGA remains 196.50 MHz.
