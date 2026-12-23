#!/bin/bash
set -eu
P=$(realpath ../riscv-sequential-gate/fpga)
v=$1;seed=$2
mkdir -p "$v/sweep$seed"
cd "$v/sweep$seed"
"$P/xc7/bin/nextpnr-xilinx" --device xc7z020clg400-1 --json ../wrapped.json -o xdc=../../fixed.xdc --sdc ../../fpga.sdc --freq 100 --timing-allow-fail --threads 2 --seed "$seed" --placer-heap-timingweight 10 --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm > run.log 2>&1
