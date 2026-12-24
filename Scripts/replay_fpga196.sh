#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/.." && pwd)
: "${NEXTPNR:=nextpnr-xilinx}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
F="$P/FPGA/spec_capture"; N="$F/native196"; D=$(mktemp -d /tmp/risv196.XXXXXX); mkdir "$D/router_replay_target196"; cd "$D/router_replay_target196"
cp "$N/target.sdc" .
"$NEXTPNR" --device xc7z020clg400-1 --json "$F/wrapped.json" -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 196 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
cmp routed.fasm "$N/routed.fasm"; cmp routed.sdf "$N/routed.sdf"
PYTHONPATH="$P/Scripts" python - "$P" <<'PY'
import sys,json
from pathlib import Path
from audit_fpga import audit
p=Path(sys.argv[1]);x=audit(Path.cwd());assert x==json.loads((p/'FPGA/spec_capture/native196/audit.json').read_text())
PY
python "$P/Scripts/sdf_crosscheck_fpga196.py" .
cp "$P/tests/vectors.hex" .; args=(); if [[ -n ${IVL_BASE:-} ]]; then args=(-B "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -DMAPPED -s tb -o fpga.vvp "$P/Technology/Xilinx/cells_sim.v" "$F/wrapped.v" "$F/fpga_mapped_state_tb.v" >compile.log 2>&1
"$VVP" fpga.vvp | tee mapped.log;grep -q 'register_values_checked=50016' mapped.log
echo "PASS FPGA 196 MHz exact replay: $D"
