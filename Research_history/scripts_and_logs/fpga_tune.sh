#!/bin/bash
set -eu
P=$(realpath ../riscv-sequential-gate/fpga)
v=$1;seed=$2;weight=$3
mkdir -p "$v/tune${seed}_w${weight}"
cd "$v/tune${seed}_w${weight}"
"$P/xc7/bin/nextpnr-xilinx" --device xc7z020clg400-1 --json ../wrapped.json -o xdc=../../fixed.xdc --sdc ../../fpga.sdc --freq 100 --timing-allow-fail --threads 2 --seed "$seed" --placer-heap-timingweight "$weight" --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm > run.log 2>&1
