#!/usr/bin/env bash
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
S="$P/ASIC/asap7_margin_2517_2pct";B="$P/ASIC/asap7_dummy_load_2536";T="$P/ASIC/asap7_route_preserving_2500"
D=$(mktemp -d);cd "$D";ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT;ln -s "$B/routed.odb" base.odb
cp "$S/"{flow.sdc,swap.tcl,audit_margin.tcl,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl,aliases.v} .
"$OPENROAD" -exit swap.tcl >swap.log 2>&1
for n in odb def v;do cmp "routed.$n" "$S/routed.$n";done
diff <(grep -v '^\*DATE' routed.spef) <(grep -v '^\*DATE' "$S/routed.spef")
"$OPENROAD" -exit audit_margin.tcl >audit_margin.log 2>&1
grep -A3 '^STRESS_BOUNDARY 2 2517' audit_margin.log;grep -A3 '^STRESS_BOUNDARY 2 2518' audit_margin.log
for f in 2536 2537;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >"audit_$f.log" 2>&1;grep -E 'worst slack|^tns' "audit_$f.log";done
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
ln -s "$P/tests/vectors.hex" vectors.hex;M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();vp=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v "$T/asap7_SEQ_for_icarus.v" aliases.v "$T/mapped_state_tb.v" >compile.log 2>&1
"$VVP" "${vp[@]}" final.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
python "$P/Scripts/verify_margin_2517.py"
echo "PASS exact native replay: $D"
