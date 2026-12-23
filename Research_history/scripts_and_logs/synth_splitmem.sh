#!/bin/bash
set -euo pipefail
P=$(realpath ../riscv-sequential-gate)
Y="$P/fpga/oss-cad-suite/bin/yosys"
LIB="$P/physical/platform/lib/NangateOpenCellLibrary_typical.lib"
variant=$1; pipe=$2; target=$3
cd "$variant"
if [ "$target" = asic ]; then
 "$Y" -Q -T -p "read_verilog ../core_splitmem.v; chparam -set PIPE $pipe riscv_core; synth -top riscv_core -flatten; dfflibmap -liberty $LIB; abc -liberty $LIB; clean; stat -liberty $LIB; write_verilog -noattr mapped.v" > asic_synth.log 2>&1
else
 "$Y" -Q -T -p "read_verilog ../core_splitmem.v; chparam -set PIPE $pipe riscv_core; synth_xilinx -family xc7 -top riscv_core -nodsp; check -assert; stat; write_json fpga.json; write_verilog -noattr fpga.v" > fpga_synth.log 2>&1
fi
