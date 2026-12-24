#!/usr/bin/env bash
set -euo pipefail
R="$(cd "$(dirname "$0")" && pwd)"; P="$(cd "$R/../.." && pwd)"
: "${YOSYS:=yosys}" "${IVERILOG:=iverilog}" "${VVP:=vvp}" "${NEXTPNR:=nextpnr-xilinx}"
D=$(mktemp -d);ivl=();vp=();if [[ -n ${IVL_BASE:-} ]];then ivl=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
for v in fpga_spec_widelut fpga_spec_flat;do
 mkdir "$D/$v";cd "$D/$v";cp "$R/$v/"{core.v,fpga_top.v,fpga_mapped_state_tb.v} .
 ln -s "$P/tests/vectors.hex" vectors.hex
 opts='-nodsp';tb=fpga_mapped_state_tb.v
 if [[ $v == fpga_spec_flat ]];then opts='-nodsp -nowidelut -flatten';tb=fpga_flat_mapped_state_tb.v;cp "$R/$v/$tb" .;fi
 "$YOSYS" -p "read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top $opts; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v" >synth.log 2>&1
 "$IVERILOG" "${ivl[@]}" -g2012 -s tb -DMAPPED -o mapped.vvp "$P/Technology/Xilinx/cells_sim.v" wrapped.v "$tb"
 "$VVP" "${vp[@]}" mapped.vvp | tee mapped.log
 mkdir router_seed2_target200;cd router_seed2_target200;cp "$R/$v/router_seed2_target200/target.sdc" .
 set +e
 "$NEXTPNR" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
 code=$?;set -e;echo "$code" >exit
 if [[ $v == fpga_spec_flat ]];then python "$R/$v/audit_flat_clock.py" . "$P"
 else PYTHONPATH="$P/Scripts" python -c 'from audit_fpga import audit;from pathlib import Path;print(audit(Path.cwd()))';fi
done
