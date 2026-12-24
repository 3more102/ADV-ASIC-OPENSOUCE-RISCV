#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
S="$P/ASIC/asap7_output_locality_2509";B="$P/ASIC/asap7_route_preserving_2500";D=$(mktemp -d /tmp/riscv2509.XXXXXX);cd "$D"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
ln -s "$P/Research_history/20261223_1830/ASAP7_pilot/platform" platform
cp "$B/routed.odb" routed.odb
cp "$S"/{flow.sdc,relocate.tcl,route_moved.tcl,pin_plan.tcl} .
"$OPENROAD" -exit relocate.tcl >relocate.log 2>&1
"$OPENROAD" -exit route_moved.tcl >route_moved.log 2>&1
test ! -s moved_drc.txt
for n in odb def v;do cmp "moved_routed.$n" "$S/routed.$n";done
diff <(grep -v '^\*DATE' "$S/routed.spef") <(grep -v '^\*DATE' moved_routed.spef)
mkdir audit;cd audit;ln -s ../multiVT multiVT;ln -s ../moved_routed.odb routed.odb;ln -s ../moved_routed.spef routed.spef;cp "$S"/{flow.sdc,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl} .
for f in 2509 2510;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|^tns' audit_$f.log;done
grep -q 'worst slack 0.068320' audit_2509.log
grep -q 'worst slack 0.300732' audit_2509.log
grep -q 'worst slack -0.090469' audit_2510.log
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
cd "$D";cp "$P/tests/vectors.hex" .;M=platform/verilog/stdcell;args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp moved_routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v "$B/asap7_SEQ_for_icarus.v" "$B/VT_functional_aliases.v" "$B/mapped_state_tb.v" >compile.log 2>&1
"$VVP" final.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS ASAP7 2509 output-locality detailed route: $D"
