#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
S="$P/ASIC/asap7_fresh_readyclone_2477"
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
D=$(mktemp -d /tmp/asap7_fresh2477.XXXXXX);cd "$D"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
ln -s "$P/Research_history/20261223_1830/ASAP7_pilot/platform" platform
cp "$S"/{flow.sdc,route.tcl,audit_routed.tcl,audit_constants_asap7.tcl,check_direct.tcl,asap7_SEQ_for_icarus.v,VT_functional_aliases.v,mapped_state_tb.v} .
if [[ ${1:-} == --reroute ]]; then
 cp "$S/padded.global.odb" .
 "$OPENROAD" -exit route.tcl >route.log 2>&1
 test ! -s routed.drc
else
 cp "$S"/{routed.odb,routed.v,routed.def} .
 cp "$P/Verification/asap7_fresh_readyclone_2477_replay/extract.tcl" .
 "$OPENROAD" -exit extract.tcl >extract.log 2>&1
 diff <(grep -v '^\*DATE' "$S/routed.spef") <(grep -v '^\*DATE' routed.spef)
fi
for f in 2477 2478;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|tns' audit_$f.log;done
grep -q 'worst slack 0.100545' audit_2477.log
grep -q 'worst slack 3.018114' audit_2477.log
grep -q 'worst slack -0.062381' audit_2478.log
"$OPENROAD" -exit check_direct.tcl >drc.log 2>&1
test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
cp "$P/tests/vectors.hex" .
M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell"; args=();if [[ -n ${IVL_BASE:-} ]]; then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o mapped.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v mapped_state_tb.v >compile.log 2>&1
"$VVP" mapped.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS 2477 MHz independent RCX, native direct DRC and mapped state replay; evidence in $D"
