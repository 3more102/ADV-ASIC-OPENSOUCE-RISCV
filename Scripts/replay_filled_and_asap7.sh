#!/usr/bin/env bash
# Re-evaluate exact archived native ODB/SPEF and rerun mapped function.
# Requires matching open-source OpenROAD and Icarus, and pinned PDK assets in ZIP.
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
D=$(mktemp -d /tmp/rv_native_replay.XXXXXX);echo "Replay output $D"
F=${1:?use 2067, 2011 or 2116}
if [[ $F == 2116 ]];then
  A="$R/ASIC/asap7_mixed_2116";cd "$D";cp "$A"/{routed.odb,routed.spef,routed.v,routed.drc,flow_1900.sdc,audit_routed.tcl,audit_constants_asap7.tcl,check.tcl,NAND2x2_SL_func.v,asap7_SEQ_for_icarus.v,mapped_longer_tb.v} .
  ln -s "$R/Research_history/20261223_2030/ASAP7_multiVT_platform" platform
  M="$R/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell"
  for n in 2116 2117;do SDC_FILE=flow_1900.sdc FREQ_MHZ=$n "$OPENROAD" -exit audit_routed.tcl >audit_$n.log 2>&1;grep -E 'worst slack|tns ' audit_$n.log;done
  "$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
  model=("$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v NAND2x2_SL_func.v); source=routed.v
else
  [[ $F == 2067 || $F == 2011 ]];A="$R/ASIC/nangate45_filled_$F";cd "$D";cp "$A"/{carry1000.odb,carry1000.spef,carry1000.v,carry1000.drc,freq_fine.tcl,final_peak.tcl,check.tcl} .
  cp "$R/ASIC/native/mapped_longer_tb.v" .
  export MODE=carry1000 PLATFORM="$R/Technology/Nangate45"
  # Paths in the existing Technology inventory are checked before use.
  [[ -e "$PLATFORM/lib/NangateOpenCellLibrary_typical.lib" ]] || { echo 'Set PLATFORM to the matching Nangate45 platform with LEF, Liberty and RC Tcl.';exit 1; }
  "$OPENROAD" -exit freq_fine.tcl >freq_fine.log 2>&1;cat freq_fine.log
  "$OPENROAD" -exit final_peak.tcl >final_peak.log 2>&1
  grep -v 'FILLCELL_X[[:digit:]]\+ PHYS_FILL' carry1000.v >logic.v;source=logic.v
  model=("${CELL_SIM:-$PLATFORM/cell_sim.v}")
fi
cp "$R/tests/vectors.hex" .
args=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o mapped.vvp "$source" "${model[@]}" mapped_longer_tb.v >mapped.compile.log 2>&1
"$VVP" mapped.vvp | tee mapped.log
grep -q '^PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=16065' mapped.log
# Use one thread for memory-heavy independent DRC checking.
sed 's/set_thread_count 2/set_thread_count 1/' check.tcl >check_single.tcl
"$OPENROAD" -exit check_single.tcl >supplemental_drc.log 2>&1
test ! -s supplemental_drc.txt
printf 'PASS native supplementary DRC, mapped function. Compare STA with archived evidence; no foundry signoff.\n'
