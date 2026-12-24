#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
S="$P/ASIC/asap7_clock_leaf_2517";B="$P/ASIC/asap7_output_locality_2509";F="$P/ASIC/asap7_route_preserving_2500"
D=$(mktemp -d /tmp/riscv2517.XXXXXX);cd "$D"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
cp "$B/routed.odb" base.odb
cp "$S"/{flow.sdc,opt.tcl,route.tcl} .
"$OPENROAD" -exit opt.tcl >opt.log 2>&1
"$OPENROAD" -exit route.tcl >route.log 2>&1
test ! -s wide_drc.txt
for n in odb def v;do cmp "wide_routed.$n" "$S/routed.$n";done
diff <(grep -v '^\*DATE' "$S/routed.spef") <(grep -v '^\*DATE' wide_routed.spef)
mkdir audit;cd audit;ln -s ../multiVT multiVT;ln -s ../wide_routed.odb routed.odb;ln -s ../wide_routed.spef routed.spef;cp "$S"/{flow.sdc,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl} .
for f in 2517 2518;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|^tns' audit_$f.log;done
grep -q 'worst slack 0.097103' audit_2517.log
grep -q 'worst slack 1.168385' audit_2517.log
grep -q 'worst slack -0.060660' audit_2518.log
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
cd "$D";cp "$P/tests/vectors.hex" .;M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp wide_routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v "$F/asap7_SEQ_for_icarus.v" "$S/aliases.v" "$F/mapped_state_tb.v" >compile.log 2>&1
"$VVP" final.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS ASAP7 2517 resized clock leaves detailed route: $D"
