#!/bin/sh
set -u
P=<ARCHIVE_ROOT>
<WORKSPACE>/riscv-sequential-gate/fpga/xc7/bin/nextpnr-xilinx --device xc7z020clg400-1 --json ../wrapped.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 200 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
echo $? >exit
