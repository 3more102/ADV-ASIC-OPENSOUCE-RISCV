#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
P=<ARCHIVE_ROOT>;M=<RUN_DIR>/models
ln -s "$P/ASIC/asap7_margin_resize_2538/routed.odb" base.odb
ln -s "$P/ASIC/asap7_margin_resize_2538/routed.spef" base.spef
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
cp "$P/ASIC/asap7_margin_resize_2538/flow.sdc" .
OR=<WORKSPACE>/riscv-sequential-gate/physical/openroad.sh
for c in TT SS FF;do f=2281;[ "$c" != TT ]||f=2538
 CORNER=$c CORNER_LIB_DIR="$M/$c" FREQ_MHZ=$f "$OR" -exit screen.tcl >"$c.log" 2>&1;echo $? >"$c.exit"
done
