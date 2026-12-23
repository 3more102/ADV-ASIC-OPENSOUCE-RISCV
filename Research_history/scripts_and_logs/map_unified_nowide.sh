#!/bin/bash
set -eu
P=$(realpath ../riscv-sequential-gate/fpga)
v=$1;p=$2
cd "$v"
"$P/oss-cad-suite/bin/yosys" -Q -T -p "read_verilog ../core_unified_shift.v ../fpga_top.v; chparam -set PIPE $p top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v" > wrapped_synth.log 2>&1
