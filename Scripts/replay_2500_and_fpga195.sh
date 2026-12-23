#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${OPENROAD:=openroad}" "${IVERILOG:=iverilog}" "${VVP:=vvp}" "${NEXTPNR:=nextpnr-xilinx}"
S="$P/ASIC/asap7_route_preserving_2500";D=$(mktemp -d /tmp/risvc2500.XXXXXX);cd "$D"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
ln -s "$P/Research_history/20261223_1830/ASAP7_pilot/platform" platform
cp "$P/ASIC/asap7_route_preserving_2490/routed.odb" base.odb
cp "$S"/{flow.sdc,swap.tcl,audit_routed.tcl,check_direct.tcl,audit_constants_asap7.tcl,asap7_SEQ_for_icarus.v,VT_functional_aliases.v,mapped_state_tb.v} .
"$OPENROAD" -exit swap.tcl >swap.log 2>&1
for n in routed.odb routed.def routed.v;do cmp "$n" "$S/$n";done
diff <(grep -v '^\*DATE' "$S/routed.spef") <(grep -v '^\*DATE' routed.spef)
for f in 2500 2501;do SDC_FILE=flow.sdc FREQ_MHZ="$f" "$OPENROAD" -exit audit_routed.tcl >audit_$f.log 2>&1;grep -E 'worst slack|^tns' audit_$f.log;done
grep -q 'worst slack 0.128827' audit_2500.log;grep -q 'worst slack 0.389813' audit_2500.log;grep -q 'worst slack -0.031128' audit_2501.log
"$OPENROAD" -exit check_direct.tcl >drc.log 2>&1;test ! -s supplemental_drc.txt
"$OPENROAD" -exit audit_constants_asap7.tcl >constants.log 2>&1
cp "$P/tests/vectors.hex" .; M=platform/verilog/stdcell; args=();if [[ -n ${IVL_BASE:-} ]]; then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o mapped.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v mapped_state_tb.v >compile.log 2>&1
"$VVP" mapped.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
F="$P/FPGA/spec_capture";mkdir "$D/router_replay_target195";cd "$D/router_replay_target195"
cp "$F/native195/target.sdc" .
"$NEXTPNR" --device xc7z020clg400-1 --json "$F/wrapped.json" -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 195 --threads 2 --seed 2 --placer-heap-timingweight 30 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
cmp routed.fasm "$F/native195/routed.fasm";cmp routed.sdf "$F/replay195/routed.sdf"
PYTHONPATH="$P/Scripts" python - "$P" <<'PY'
import sys,json
from pathlib import Path
from audit_fpga import audit
p=Path(sys.argv[1]);x=audit(Path.cwd());assert x==json.loads((p/'FPGA/spec_capture/native195/audit.json').read_text())
PY
cp "$P/tests/vectors.hex" .;"$IVERILOG" "${args[@]}" -g2012 -DMAPPED -s tb -o fpga.vvp "$P/Technology/Xilinx/cells_sim.v" "$F/wrapped.v" "$F/fpga_mapped_state_tb.v" >compile.log 2>&1
"$VVP" fpga.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS 2500 route-preserving reconstruction and 195 MHz FPGA replay: $D"
