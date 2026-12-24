#!/usr/bin/env bash
set -euo pipefail
R="$(cd "$(dirname "$0")" && pwd)"
P="$(cd "$R/../.." && pwd)"
: "${OPENROAD:=openroad}" "${YOSYS:=yosys}" "${IVERILOG:=iverilog}" "${VVP:=vvp}" "${NEXTPNR:=nextpnr-xilinx}"
D=$(mktemp -d);echo "Replay root $D"
ivl=();vp=();if [[ -n ${IVL_BASE:-} ]]; then ivl=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
arc="$P/Research_history/20261224_0900/fpga_lutram_direct_we"
for v in fpga_lutram_result_predecode fpga_lutram_free_result; do
 mkdir -p "$D/$v";cd "$D/$v"
 cp "$R/$v/"{core.v,new.v,gold.v,rtl_tb.v,protocol_miter_tb.v,carry_reset_directed_tb.v,negative_tb.v,base_mapped_state_tb.v,make_lutram_tb.py,fpga_top.v} .
 ln -s "$P/tests/vectors.hex" vectors.hex
 for k in rtl negative carry_reset_directed; do
  params=();if [[ $k != carry_reset_directed ]]; then params=(-Ptb.PIPE=2);fi
  "$IVERILOG" "${ivl[@]}" -g2012 -s tb "${params[@]}" -o "$k.vvp" core.v "${k}_tb.v"
  "$VVP" "${vp[@]}" "$k.vvp" | tee "$k.log"
 done
 "$IVERILOG" "${ivl[@]}" -g2012 -s tb -o miter.vvp gold.v new.v protocol_miter_tb.v
 "$VVP" "${vp[@]}" miter.vvp | tee miter.log
 "$YOSYS" -p 'read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v' >synth.log 2>&1
 python make_lutram_tb.py
 "$IVERILOG" "${ivl[@]}" -g2012 -s tb -DMAPPED -o mapped.vvp "$P/Technology/Xilinx/cells_sim.v" wrapped.v lutram_mapped_state_tb.v >mapped.compile.log 2>&1
 "$VVP" "${vp[@]}" mapped.vvp | tee mapped.log
 grep -q 'replica_values_checked=100032' mapped.log
 mkdir router_seed1_target200;cd router_seed1_target200;cp "$R/$v/router_seed1_target200/target.sdc" .
 set +e
 "$NEXTPNR" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 1 --placer-heap-timingweight 60 --placer-heap-critexp 4 --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
 code=$?;set -e;echo "$code" >exit
 PYTHONPATH="$P/Scripts" python -c 'from audit_fpga import audit;import json;from pathlib import Path;Path("audit.json").write_text(json.dumps(audit(Path.cwd()),indent=2)+"\n")'
done
mkdir "$D/fpga_lutram_seed2_target197";cd "$D/fpga_lutram_seed2_target197";cp "$R/fpga_lutram_seed2_target197/target.sdc" .
set +e
"$NEXTPNR" --device xc7z020clg400-1 --json "$arc/wrapped.json" -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 197 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
code=$?;set -e;echo "$code" >exit
cmp routed.fasm "$arc/router_notmg_target200/routed.fasm";cmp routed.sdf "$arc/router_notmg_target200/routed.sdf"
for v in asic_sibling_cap_screen asic_root_cap_reset_screen asic_derate_sensitivity;do
 mkdir "$D/$v";cd "$D/$v"
 ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
 ln -s "$P/ASIC/asap7_dummy_load_2536/routed.odb" base.odb
 ln -s "$P/ASIC/asap7_dummy_load_2536/routed.spef" base.spef
 cp "$R/$v/flow.sdc" .
 script=screen;[[ $v != asic_derate_sensitivity ]]||script=sensitivity
 cp "$R/$v/$script.tcl" .
 "$OPENROAD" -exit "$script.tcl" >"$script.log" 2>&1
done
mkdir "$D/asic_leaf_nopa"; cd "$D/asic_leaf_nopa"
ln -s "$P/Research_history/20261223_2030/ASAP7_multiVT_platform" multiVT
ln -s "$P/Research_history/20261224_0900/asic_leaf_rebalance/changed_global.odb" changed_global.odb
cp "$R/asic_leaf_nopa/"{route.tcl,flow.sdc} .
set +e
"$OPENROAD" -exit route.tcl >route.log 2>&1
code=$?;set -e;echo "$code" >route.exit
echo "Research (not peak acceptance): $D"
