#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/../.." && pwd)
: "${NEXTPNR:=nextpnr-xilinx}" "${YOSYS:=yosys}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
N="$P/Research_history/20261224_1230/fpga_unconditional_result"; D=$(mktemp -d);cd "$D"
cp "$N/"{base.v,derive_unconditional_result.py,fpga_top.v,rtl_tb.v,protocol_miter_tb.v,negative_tb.v,carry_reset_directed_tb.v} .
ln -s "$P/tests/vectors.hex" vectors.hex
python derive_unconditional_result.py
args=(); vp=(); if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o rtl.vvp core.v rtl_tb.v
"$VVP" "${vp[@]}" rtl.vvp
"$IVERILOG" "${args[@]}" -g2012 -s tb -o protocol.vvp gold.v new.v protocol_miter_tb.v
"$VVP" "${vp[@]}" protocol.vvp
"$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o negative.vvp core.v negative_tb.v
"$VVP" "${vp[@]}" negative.vvp
"$IVERILOG" "${args[@]}" -g2012 -s tb -o reset.vvp core.v carry_reset_directed_tb.v
"$VVP" "${vp[@]}" reset.vvp
"$YOSYS" -p 'read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v' >synth.log
"$IVERILOG" "${args[@]}" -g2012 -DMAPPED -s tb -o mapped.vvp "$P/Technology/Xilinx/cells_sim.v" wrapped.v "$P/FPGA/spec_capture/fpga_mapped_state_tb.v"
"$VVP" "${vp[@]}" mapped.vvp
mkdir router;cd router;cp "$N/router_target200/target.sdc" .
set +e
"$NEXTPNR" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
r=$?;set -e
test "$r" = 1
PYTHONPATH="$P/Scripts" python - "$N" <<'PY'
import json,sys
from pathlib import Path
from audit_fpga import audit
a=audit(Path.cwd()); assert a==json.loads((Path(sys.argv[1])/'router_target200/audit.json').read_text())
print('PASS exact native audit; target 200 MHz still FAIL at',a['mhz'])
PY
