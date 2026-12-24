# 10:30 research iteration
- Accepted companion: 53 VT substitutions, 2536 MHz TT and 2084 MHz SS; actual FF hold remains open. Native/independent replay, exact geometry and mapping in ASIC/asap7_corner_2084 and Verification/asap7_corner_2084_replay.
- Six OR-tree/hold VT swaps alone reach 2084 MHz SS; 47 non-output FF swaps reduce FF violations but do not solve worst hold. Combined companion preserves nominal and artificial stress boundary. All raw candidate logs included.
- Actual upstream SS/FF models are fetched from pinned ORFS commit with exact Git blob and SHA-256 validation; one Git link resolves to the exact target. The 30 large upstream Liberty dependencies are not embedded.
- FPGA route reimport aborts (134); five anchored BELs applied, route 164.528 MHz fails strict 200 MHz. Neither is accepted. Best 196.502 MHz unchanged.
- Two historical deterministic gzip archives compacted with exact raw-tar reference patches; original SHA-256 unchanged.
