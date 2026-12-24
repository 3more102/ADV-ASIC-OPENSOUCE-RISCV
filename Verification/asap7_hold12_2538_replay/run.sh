#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
P=<ARCHIVE_ROOT>;M=<RUN_DIR>/models
OR=<WORKSPACE>/riscv-sequential-gate/physical/openroad.sh
"$OR" -exit import_clean.tcl >import.log 2>&1;echo $? >import.exit;cmp base.def fresh.def
"$OR" -exit opt.tcl >opt.log 2>&1;echo $? >opt.exit
set +e
timeout 900 "$OR" -exit route.tcl >route.log 2>&1;rc=$?;echo "$rc" >route.exit
[ "$rc" = 0 ] || exit "$rc"
for f in 2537 2538 2539;do SDC_FILE=flow.sdc FREQ_MHZ=$f "$OR" -exit audit_routed.tcl >audit_$f.log 2>&1;echo $? >audit_$f.exit;done
for c in SS FF;do a=$c;[ "$c" != SS ]||a=SS_boundary
 CORNER=$c CORNER_LIB_DIR="$M/$c" "$OR" -exit audit_$a.tcl >audit_$a.log 2>&1;echo $? >audit_$a.exit;done
CORNER=FF CORNER_LIB_DIR="$M/FF" "$OR" -exit hold_all.tcl >hold_all.log 2>&1;echo $? >hold_all.exit
"$OR" -exit audit_margin_extended.tcl >audit_margin_extended.log 2>&1;echo $? >audit_margin_extended.exit
grep -A3 'CORNER_POINT SS' audit_SS_boundary.log;grep '^worst slack' audit_2538.log
