#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/../.." && pwd)
: "${NEXTPNR:=nextpnr-xilinx}" "${YOSYS:=yosys}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
D=$(mktemp -d);args=();vp=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
for trial in fpga_grouped_result_pipeline fpga_sequential_mapper_spec;do
 N="$P/Research_history/20261224_1300/$trial";mkdir "$D/$trial";cd "$D/$trial";cp "$N/"{core.v,fpga_top.v,fpga_mapped_state_tb.v} .
 flags=()
 if [ "$trial" = fpga_sequential_mapper_spec ];then flags=(-dff);else
   cp "$N/"{gold.v,new.v,transaction_miter_tb.v,rtl_tb.v,negative_tb.v,carry_reset_directed_tb.v} .
   ln -s "$P/tests/vectors.hex" vectors.hex
   "$IVERILOG" "${args[@]}" -g2012 -s tb -Ptb.PIPE=2 -o rtl.vvp core.v rtl_tb.v
   "$VVP" "${vp[@]}" rtl.vvp
   "$IVERILOG" "${args[@]}" -g2012 -s tb -o tx.vvp gold.v new.v transaction_miter_tb.v; "$VVP" "${vp[@]}" tx.vvp
 fi
 "$YOSYS" -p "read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut ${flags[*]}; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v" >synth.log
 [ -e vectors.hex ]||ln -s "$P/tests/vectors.hex" vectors.hex
 "$IVERILOG" "${args[@]}" -g2012 -DMAPPED -s tb -o mapped.vvp "$P/Technology/Xilinx/cells_sim.v" wrapped.v fpga_mapped_state_tb.v
 "$VVP" "${vp[@]}" mapped.vvp
 for target in 200 1967;do
  [ "$target" = 200 ]||[ "$trial" = fpga_grouped_result_pipeline ]||continue
  mkdir "router_target$target";cd "router_target$target";cp "$N/router_target$target/target.sdc" .
  freq=200;[ "$target" = 200 ]||freq=196.7
  set +e
  "$NEXTPNR" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq "$freq" --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
  r=$?;set -e;test "$r" = 1
  if [ "$target" = 200 ];then PYTHONPATH="$P/Scripts" python - "$N/router_target$target" <<'PY'
import json,sys
from pathlib import Path
from audit_fpga import audit
assert audit(Path.cwd())==json.loads((Path(sys.argv[1])/'audit.json').read_text())
PY
  else
   mkdir -p ../Constraints ../Technology/Xilinx;cp "$P/Constraints/fixed.xdc" ../Constraints/;cp "$P/Technology/Xilinx/package_pins.csv" ../Technology/Xilinx/
   cp "$N/router_target$target/audit_fpga_frac.py" .
   python - "$N/router_target$target" <<'PY'
import json,sys
from pathlib import Path
from audit_fpga_frac import audit
assert audit(Path.cwd())==json.loads((Path(sys.argv[1])/'audit.json').read_text())
PY
  fi
  cd ..
 done
done
echo "All routed comparisons still FAIL at their strict targets; exact scoped audit replays."
