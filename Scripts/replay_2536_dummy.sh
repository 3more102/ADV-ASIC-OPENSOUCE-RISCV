#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
S="$P/ASIC/asap7_dummy_load_2536";B="$P/ASIC/asap7_hold_margin_2532";F="$P/ASIC/asap7_route_preserving_2500"
D=$(mktemp -d /tmp/riscv2536dummy.XXXXXX);cd "$D"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
cp "$B/routed.odb" base.odb
cp "$S"/{flow.sdc,swap.tcl} .
"$OPENROAD" -exit swap.tcl >swap.log 2>&1
test ! -s "$P/ASIC/asap7_leaf_rebalance_2532/routed.drc"
for n in odb def v;do cmp "routed.$n" "$S/routed.$n";done
diff <(grep -v '^\*DATE' "$S/routed.spef") <(grep -v '^\*DATE' routed.spef)
mkdir audit;cd audit;ln -s ../multiVT multiVT;ln -s ../routed.odb routed.odb;ln -s ../routed.spef routed.spef;cp "$S"/{flow.sdc,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl} .
for f in 2536 2537;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|^tns' audit_$f.log;done
grep -q 'worst slack 0.020928' audit_2536.log
grep -q 'worst slack 3.084671' audit_2536.log
grep -q 'worst slack -0.134504' audit_2537.log
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
cd "$D";cp "$P/tests/vectors.hex" .;M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v "$F/asap7_SEQ_for_icarus.v" "$S/aliases.v" "$F/mapped_state_tb.v" >compile.log 2>&1
"$VVP" final.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS ASAP7 2536 independent route-preserving CTS dummy removal from exact 2532 checkpoint: $D"
