# RISC-V | ASIC vs FPGA — open-source timing research

**Independent educational RV32I subset**, authored for Advanced Digital ASIC Design. The project compares timing optimization in open-source ASIC physical design and FPGA implementation. It is not the unavailable original proprietary course RTL, full ISA certification, fabricated silicon, measured board hardware, or foundry signoff.

## Verified report snapshot (24 December 2026)

| Implementation | Native tool result | Scope |
|---|---:|---|
| Nangate45 ASIC | 2.067 GHz | Post-route extracted TT; setup/hold positive, native DRC/electrical checks clean. Separate 2.011 GHz filled no-marker educational GDS experiment. |
| Predictive ASAP7 ASIC | 2.500 GHz (route-preserving ECO); 2.477 GHz (fresh route) | 2.500 GHz uses 22 same-geometry clock leaf VT swaps (16 additional on 2.490 GHz) on the fresh 2.477 GHz routed base. ECO setup +0.128827 ps, hold +0.389813 ps, TNS 0; 2.501 GHz fails. Independent ECO reconstruction, direct DRC zero both, mapped simulation PASS. Not a fresh 2.500 GHz PnR. |
| XC7Z020CLG400-1 FPGA | 195.0838928 MHz | Same XC7Z020CLG400-1; strict 195.0078125 MHz constraint passes. Four native/replay routes (strict 192/195) have byte-identical FASM; 4,435/4,435 timing points. No board measurement. |

The fresh 2.477 GHz ASAP7 design adds DECODE and isolated READY output, with 32 PC output flip-flops; the 2.500 GHz ECO preserves its routing and logic. Both final ECO mapped simulations pass 1,563 retirements, 50,016 architectural values, and 17,628 cycles. 92 Liberty/LEF/GDS signal-geometry pairs match except threshold implants; targeted VT.AUX.2 overlap zero. No full GDS rule deck or independently rebuilt full PnR claimed. The FPGA captures inputs speculatively within FETCH/MEM while preserving accepted-handshake transitions; mapped state and 20,000-cycle randomized miter pass, with native SDF critical route arcs totaling 4.301 ns and total path 5.126 ns.

FPGA -3 speed-grade experiment and historical alternatives are distinct investigations, not same-grade improvement claims. All accepted FPGA/ASIC comparisons keep the explicit original constraints and disclose the technology, scope, and verification limits. See the study notes for the complete chronology and commands.

## Report and evidence

- [Five-page report (PDF)](docs/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf): student ID removed; image and report content otherwise preserved.
- [Publication manifest](docs/PUBLICATION_MANIFEST.tsv): explicit archive path, source SHA-256, published path and SHA-256 or omission reason for every original file.
- [Native screenshots](Figures/): actual tool captures; original PNG bytes retained.
- [Latest ASAP7 2.500 GHz route-preserving ECO](ASIC/asap7_route_preserving_2500/) and [independent ECO reconstruction](Verification/asap7_route_preserving_2500_replay/); [prior 2.490 GHz ECO](ASIC/asap7_route_preserving_2490/); [2.477 GHz full fresh route](ASIC/asap7_fresh_readyclone_2477/).
- [FPGA strict-195 native/replay evidence](FPGA/spec_capture/); earlier [strict-190 verification](FPGA/strict190/).

Published: 1,787 of 2,277 logical archive paths in this source/evidence snapshot (including redacted derivatives and manifest metadata), plus this README and public manifest. 490 larger generated/third-party or unsupported files omitted as identified in the manifest. All 38 selected original native PNG paths are present (27 unique images).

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

## Compact evidence archive restoration

The prior 2.477 GHz private data ZIP is a separate lossless evidence package; the public repository now contains the documented 2.500 GHz / FPGA 195 MHz shareable source and evidence snapshot. The private archive is being updated separately. The previous verified archive is 488,885,546 bytes with SHA-256 `a9f52752f47e3f2e67e1e3483cb95bad8eeabf93f21e1d6a29660cf9b2f74141`. After unzipping that complete package, from its root run:

```sh
python3 Scripts/restore_duplicate_evidence.py
sha256sum -c SHA256SUMS
```

The restoration script verifies and expands 304 unique history members from one lossless `Research_history/20261224_trials_lossless.tar.xz` payload and restores 147 byte-identical duplicate evidence paths, checking exact SHA-256 identities. The compact archive was checked for CRC integrity, all 1,976 logical hashes, and restoration of missing source/duplicate paths. The accepted 2.477 GHz artifacts remain directly available in that extracted private package. The archived SHA-256 and duplicate maps remain the previously verified private ZIP snapshot until the new private ZIP is finalized; the publication manifest identifies the current public logical source/evidence snapshot. The compressed payload and omitted raw third-party/generated files are not published here; the archival map and publication manifest record their paths and hashes. The restoration command requires the full original package, not a GitHub checkout.

## Publication boundary

This repository is a public project-source/evidence release, not a mirror of the entire full working extraction. The separate full data archive contains larger generated native ODB/SPEF/DEF/GDS/FASM/SDF files, historical archives, and externally sourced technology models. These are not redistributed here where size or redistribution rights are unclear; the manifest identifies the source path, hash and reason. Existing copyright notices in included files are retained. No default new code license is asserted without the author's selection. Only a student ID is redacted in the public report/source notes. Native numerical evidence is never changed or regenerated for presentation.
