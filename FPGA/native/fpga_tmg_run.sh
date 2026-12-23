#!/bin/bash
W=/workspace/scratch/28f8c030598d/riscv-own; B=/tmp/bankselect_replay; N="$W/../riscv-sequential-gate/fpga/xc7/bin/nextpnr-xilinx"
f="$1"; d="$B/router_tmg_target$f"; mkdir -p "$d"; cd "$d"; python -c "print('create_clock -name clk -period %.12f [get_ports clk]'%(1000/$f))" > target.sdc
"$N" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$W/fixed.xdc" --sdc target.sdc --freq "$f" --threads 2 --seed 2 --placer-heap-timingweight 30 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm >run.log 2>&1
echo $? >route.exit
cd "$W"; P="$d" python - <<'PY'
from audit_fpga import audit
from pathlib import Path
import json,os
p=Path(os.environ['P'])
if (p/'route.exit').read_text().strip()=='0':
 x=audit(p);(p/'audit.json').write_text(json.dumps(x,indent=2));print(x)
PY
