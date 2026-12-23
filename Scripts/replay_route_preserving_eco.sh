#!/usr/bin/env bash
# Recheck exact archived 2195 MHz route-preserving ODB/SPEF and actual register-state functionality.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); : "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
A="$R/ASIC/asap7_route_preserving_2195"; E=$(mktemp -d /tmp/asap7_2195_replay.XXXXXX);echo "Output: $E";cd "$E"
for x in odb spef v;do cp "$A/target.$x" "routed.$x";done
cp "$A"/{flow_1900.sdc,audit_routed.tcl,audit_constants_asap7.tcl,NAND2x2_SL_func.v,asap7_SEQ_for_icarus.v,LVT_functional_aliases.v,mapped_state_tb.v} .
ln -s "$R/Research_history/20261223_2030/ASAP7_multiVT_platform" platform;cp "$R/tests/vectors.hex" .
for f in 2195 2196;do SDC_FILE=flow_1900.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|tns' audit_$f.log;done
grep -q 'worst slack 0.077591' audit_2195.log;grep -q 'worst slack 2.941605' audit_2195.log;grep -q 'worst slack -0.129854' audit_2196.log
sed 's/target.odb/routed.odb/' "$A/check_direct.tcl" >check.tcl;"$OPENROAD" -exit check.tcl >supplemental_drc.log 2>&1;test ! -s supplemental_drc.txt
M="$R/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o mapped.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v NAND2x2_SL_func.v LVT_functional_aliases.v mapped_state_tb.v >mapped.compile.log 2>&1
"$VVP" mapped.vvp | tee mapped.log;grep -q 'retired=1563 register_values_checked=50016 total_cycles=16065' mapped.log
printf 'PASS exact extracted and mapped state replay. No fresh detailed reroute/foundry signoff claim.\n'
