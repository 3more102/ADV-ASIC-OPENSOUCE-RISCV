#!/usr/bin/env bash
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
S="$P/ASIC/asap7_corner_2084"; B="$P/ASIC/asap7_margin_2517_2pct"; T="$P/ASIC/asap7_route_preserving_2500"
C="$P/Research_history/20261224_1030/corner_models"
D=$(mktemp -d); cd "$D"
# Resolve official pinned and SHA-verified upstream model inputs, not embedded in package.
python "$C/reproduce_corner_inputs.py"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT;ln -s "$B/routed.odb" base.odb
cp "$S/"{flow.sdc,swap.tcl,audit_margin.tcl,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl,audit_SS.tcl,audit_FF.tcl,hold_all.tcl,bind_all.tcl,VT_functional_aliases.v,asap7_SEQ_for_icarus.v} .
TARGET_VT=L "$OPENROAD" -exit swap.tcl >swap.log 2>&1
for n in odb def v;do cmp "routed.$n" "$S/routed.$n";done
diff <(grep -v '^\*DATE' routed.spef) <(grep -v '^\*DATE' "$S/routed.spef")
"$OPENROAD" -exit audit_margin.tcl >audit_margin.log 2>&1
for f in 2536 2537;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >"audit_$f.log" 2>&1;done
for c in SS FF;do
 CORNER="$c" CORNER_LIB_DIR="$D/models/$c" "$OPENROAD" -exit "audit_$c.tcl" >"audit_$c.log" 2>&1
 diff <(grep -A3 '^CORNER_POINT' "audit_$c.log") <(grep -A3 '^CORNER_POINT' "$S/audit_$c.log")
 CORNER="$c" CORNER_LIB_DIR="$D/models/$c" "$OPENROAD" -exit bind_all.tcl >"bind_$c.log" 2>&1
 grep -q 'BIND_TOTAL 8793 TYPES 143 MISMATCH 0 BAD 0' "bind_$c.log"
done
CORNER=FF CORNER_LIB_DIR="$D/models/FF" "$OPENROAD" -exit hold_all.tcl >hold_all.log 2>&1
diff <(sed -n '/^Startpoint /,$p' hold_all.log) <(sed -n '/^Startpoint /,$p' "$S/hold_all.log")
"$OPENROAD" -exit check_direct.tcl >direct.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
ln -s "$P/tests/vectors.hex" vectors.hex;M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell";args=();vp=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v "$T/mapped_state_tb.v" >compile.log 2>&1
"$VVP" "${vp[@]}" final.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
python "$P/Scripts/verify_corner_2084.py"
echo "PASS replay: $D; FF hold remains open (expected)."
