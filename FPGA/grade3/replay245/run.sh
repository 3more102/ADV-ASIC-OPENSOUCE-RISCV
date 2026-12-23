#!/bin/bash
W=/workspace/scratch/28f8c030598d/riscv-own; N="$W/../riscv-sequential-gate/fpga/xc7/bin/nextpnr-xilinx"
cd /tmp/fpga_speedgrade3_probe/router_grade3_replay_target245
printf 'create_clock -name clk -period 4.081632653061 [get_ports clk]\n' >target.sdc
timeout 420 "$N" --device xc7z020clg400-3 --json /tmp/bankselect_replay/wrapped.json -o "xdc=$W/fixed.xdc" --sdc target.sdc --freq 245 --threads 2 --seed 2 --placer-heap-timingweight 30 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
s=$?;echo "$s" >route.exit
if test "$s" = 0;then cd "$W"; P=/tmp/fpga_speedgrade3_probe/router_grade3_replay_target245 PYTHONDONTWRITEBYTECODE=1 python - <<'PY'
import sys;sys.path.insert(0,"/tmp/fpga_speedgrade3_probe");from audit_grade3 import audit
from pathlib import Path
import json,os
p=Path(os.environ['P']);x=audit(p);(p/'audit.json').write_text(json.dumps(x,indent=2));print(x)
PY
fi
