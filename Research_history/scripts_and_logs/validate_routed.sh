#!/bin/bash
set -euo pipefail
P=$(realpath ../riscv-sequential-gate/physical); export PLATFORM=$P/platform
I=$(realpath ../rtl-work/icarus-dist/usr)
v=$1; mode=$2; pp=$3
end=$((SECONDS+300))
while ! [ -s "$v/$mode.spef" ] || ! [ -s "$v/$mode.setup.rpt" ] || ! grep -q '^Design area' "$v/$mode.log"; do
 if [ "$SECONDS" -gt "$end" ]; then exit 3; fi
 sleep 2
done
(cd "$v"; MODE="$mode" "$P/openroad.sh" -exit ../timing_check.tcl > "$mode.audit.log" 2>&1)
(cd "$v"; DB="$mode.odb" OUT=routed_layout.csv "$P/openroad.sh" -exit ../layout.tcl > routed_layout.log 2>&1)
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=$pp -o "$v/$mode.vvp" "$v/$mode.v" "$P/cell_sim.v" mapped_tb.v > "$v/$mode.compile.log" 2>&1
"$I/bin/vvp" "$v/$mode.vvp" > "$v/$mode.function.log"
