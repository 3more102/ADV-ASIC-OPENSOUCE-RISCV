# 06:00 experimental FPGA trials
Accepted base: FPGA/spec_capture/wrapped.json. Use same fixed XDC, XC7Z020CLG400-1, target SDC in each trial. Paths below are relative to the restored package root.
```bash
P=$(pwd)
# From each router_replay_target* directory; set NEXTPNR to the matching nextpnr-xilinx.
# SA trial (bounded stop after 111+ main routing iterations, no final outputs)
"$NEXTPNR" --device xc7z020clg400-1 --json "$P/FPGA/spec_capture/wrapped.json" -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 2 --placer sa --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf
# Pending-load trial: synthesize at fpga_pending
yosys -p 'read_verilog core.v fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v'
# From its route subdir:
"$NEXTPNR" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf
```
Density trial: same accepted wrapped.json, strict 197 MHz, seed 2, timing weight 45, critexp 4, heap beta 0.97, other routing options identical; stopped after >289 iterations without strict timing closure.
