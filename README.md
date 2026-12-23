# RISC-V | ASIC vs FPGA — open-source timing research

**Independent educational RV32I subset**, authored for Advanced Digital ASIC Design. The project compares timing optimization in open-source ASIC physical design and FPGA implementation. It is not the unavailable original proprietary course RTL, full ISA certification, fabricated silicon, measured board hardware, or foundry signoff.

## Verified report snapshot (24 December 2026)

| Implementation | Native tool result | Scope |
|---|---:|---|
| Nangate45 ASIC | 2.067 GHz | Post-route extracted TT; setup/hold positive, native DRC/electrical checks clean. Separate 2.011 GHz filled no-marker educational GDS experiment. |
| Predictive ASAP7 ASIC | 2.477 GHz | Fresh DECODE/READY-output route and extracted SPEF, setup +0.100545 ps, hold +3.018114 ps, TNS 0; native and independent copied-ODB supplemental DRC zero, independent SPEF extraction and mapped simulation. 2.478 GHz fails. |
| XC7Z020CLG400-1 FPGA | 190.912567 MHz | Native internal setup estimate from accepted routed implementation; strict 185 MHz pass. Separate alternate strict 190 MHz route. No board measurement. |

The latest ASAP7 design adds a DECODE stage and isolated READY output flip-flop, with 32 PC output flip-flops. Both final mapped simulations pass 1,563 retirements, 50,016 architectural state values, and 17,628 cycles. A targeted VT.AUX.2 GDS subset passed; this is not a full GDS rule deck or independently rebuilt PnR.

FPGA -3 speed-grade experiment and historical alternatives are distinct investigations, not same-grade improvement claims. All accepted FPGA/ASIC comparisons keep the explicit original constraints and disclose the technology, scope, and verification limits. See the study notes for the complete chronology and commands.

## Report and evidence

- [Five-page report (PDF)](docs/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf): student ID removed; image and report content otherwise preserved.
- [Publication manifest](docs/PUBLICATION_MANIFEST.tsv): explicit archive path, source SHA-256, published path and SHA-256 or omission reason for every original file.
- [Native screenshots](Figures/): actual tool captures; original PNG bytes retained.
- [Latest ASAP7 fresh route](ASIC/asap7_fresh_readyclone_2477/) and [independent verification](Verification/asap7_fresh_readyclone_2477_replay/).
- [FPGA native evidence](FPGA/native/) and [strict-190 verification](FPGA/strict190/).

Published: 1,563 of 1,977 original logical archive paths in this source/evidence snapshot (including redacted derivatives and manifest metadata), plus this README and public manifest. 414 larger generated/third-party or unsupported files omitted as identified in the manifest. All 34 selected original native PNG paths are present (23 unique images).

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

The complete private data ZIP is a separate lossless evidence package; the public repository contains only the documented shareable source and evidence snapshot. The private archive is 488,885,546 bytes with SHA-256 `a9f52752f47e3f2e67e1e3483cb95bad8eeabf93f21e1d6a29660cf9b2f74141`. After unzipping that complete package, from its root run:

```sh
python3 Scripts/restore_duplicate_evidence.py
sha256sum -c SHA256SUMS
```

The restoration script verifies and expands 304 unique history members from one lossless `Research_history/20261224_trials_lossless.tar.xz` payload and restores 147 byte-identical duplicate evidence paths, checking exact SHA-256 identities. The compact archive was checked for CRC integrity, all 1,976 logical hashes, and restoration of missing source/duplicate paths. The accepted 2.477 GHz artifacts remain directly available in the extracted private package. The compressed payload and omitted raw third-party/generated files are not published here; the archival map and publication manifest record their paths and hashes. The restoration command requires the full original package, not a GitHub checkout.

## Publication boundary

This repository is a public project-source/evidence release, not a mirror of the entire full working extraction. The separate full data archive contains larger generated native ODB/SPEF/DEF/GDS/FASM/SDF files, historical archives, and externally sourced technology models. These are not redistributed here where size or redistribution rights are unclear; the manifest identifies the source path, hash and reason. Existing copyright notices in included files are retained. No default new code license is asserted without the author's selection. Only a student ID is redacted in the public report/source notes. Native numerical evidence is never changed or regenerated for presentation.
