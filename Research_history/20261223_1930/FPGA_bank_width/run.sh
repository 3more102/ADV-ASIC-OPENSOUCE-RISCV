#!/bin/bash
set -e
ROOT=/tmp/RISCV_DATA_PACKAGE
W=/workspace/scratch/28f8c030598d/riscv-own
P="$W/../riscv-sequential-gate/fpga"
I="$W/../rtl-work/icarus-dist/usr"
B="$I/lib/x86_64-linux-gnu/ivl"
cd "$1"
ln -sf "$ROOT/tests/vectors.hex" vectors.hex
"$I/bin/iverilog" -B "$B" -g2012 -s tb -Ptb.PIPE=2 -o rtl.vvp core.v /tmp/fpga_bank_sweep/longer_lazy.v >rtl.compile.log 2>&1
"$I/bin/vvp" rtl.vvp >rtl.log
"$I/bin/iverilog" -B "$B" -g2012 -s tb -o miter.vvp gold.v new.v "$ROOT/tests/protocol_miter_tb.v" >miter.compile.log 2>&1
"$I/bin/vvp" miter.vvp >miter.log
"$P/oss-cad-suite/bin/yosys" -Q -T -p "read_verilog core.v $ROOT/RTL/fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v" >synth.log 2>&1
"$I/bin/iverilog" -B "$B" -g2012 -DMAPPED -s tb -o wrapper.vvp "$P/oss-cad-suite/share/yosys/xilinx/cells_sim.v" wrapped.v "$ROOT/FPGA/native/fpga_tb_long.v" >mapped.compile.log 2>&1
"$I/bin/vvp" wrapper.vvp >mapped.log
mkdir -p target190; cd target190
echo 'create_clock -name clk -period 5.263157894737 [get_ports clk]' >target.sdc
set +e
"$P/xc7/bin/nextpnr-xilinx" --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$W/fixed.xdc" --sdc target.sdc --freq 190 --threads 2 --seed 2 --placer-heap-timingweight 30 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm >run.log 2>&1
echo $? >route.exit
