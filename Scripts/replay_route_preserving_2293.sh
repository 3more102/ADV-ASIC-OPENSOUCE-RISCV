#!/usr/bin/env bash
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
A="$R/ASIC/asap7_route_preserving_2293";D=$(mktemp -d /tmp/asap7_2293.XXXXXX);cd "$D"
sed "s|/tmp/RISCV_DATA_PACKAGE|$R|g" "$A/exact.tcl" >exact.tcl
MODE=combinputPlusPCcapture "$OPENROAD" -exit exact.tcl | tee exact.log
cmp target.odb "$A/target.odb";cmp target.def "$A/target.def";cmp target.v "$A/target.v"
diff <(grep -v '^\*DATE' target.spef) <(grep -v '^\*DATE' "$A/target.spef")
ln -s "$R/Research_history/20261223_2030/ASAP7_multiVT_platform" platform
cp "$A"/{flow_1900.sdc,audit_routed.tcl,audit_constants_asap7.tcl,check_direct.tcl,VT_functional_aliases.v,asap7_SEQ_for_icarus.v,mapped_state_tb.v} .
cp "$R/tests/vectors.hex" .; ln -s target.odb routed.odb; ln -s target.spef routed.spef
for f in 2293 2294;do SDC_FILE=flow_1900.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|tns' audit_$f.log;done
grep -q 'worst slack 0.100739' audit_2293.log;grep -q 'worst slack 1.310896' audit_2293.log;grep -q 'worst slack -0.089359' audit_2294.log
"$OPENROAD" -exit check_direct.tcl >drc.log 2>&1;test ! -s supplemental_drc.txt
M="$R/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o mapped.vvp target.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v mapped_state_tb.v >mapped.compile.log 2>&1
"$VVP" mapped.vvp | tee mapped.log; grep -q 'register_values_checked=50016' mapped.log
echo "PASS exact independent 2293 MHz reconstructed route-preserving ECO; no full reroute/signoff claim. Evidence in $D."
