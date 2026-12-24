#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
W=<RUN_DIR>
OR=<WORKSPACE>/riscv-sequential-gate/physical/openroad.sh
"$OR" -exit import_clean.tcl >import.log 2>&1;echo $? >import.exit;cmp base.def fresh.def
"$OR" -exit opt.tcl >opt.log 2>&1;echo $? >opt.exit
set +e
timeout 700 "$OR" -exit route.tcl >route.log 2>&1;rc=$?;echo "$rc" >route.exit
[ "$rc" = 0 ] || exit "$rc"
for f in 2537 2538 2539; do SDC_FILE=flow.sdc FREQ_MHZ=$f "$OR" -exit audit_routed.tcl >audit_$f.log 2>&1;echo $? >audit_$f.exit;done
CORNER=SS CORNER_LIB_DIR="$W/models/SS" "$OR" -exit audit_SS_boundary.tcl >audit_SS_boundary.log 2>&1;echo $? >audit_SS_boundary.exit
CORNER=FF CORNER_LIB_DIR="$W/models/FF" "$OR" -exit audit_FF.tcl >audit_FF.log 2>&1;echo $? >audit_FF.exit
"$OR" -exit audit_margin.tcl >audit_margin.log 2>&1;echo $? >audit_margin.exit
grep -A3 'CORNER_POINT' audit_SS_boundary.log;grep -A2 '^worst slack' audit_2538.log | head -3
