#!/usr/bin/env bash
# Replay measured 747 MHz ASIC & 135 MHz strict FPGA (independent coursework design).
# Usage: bash reproduce_native_747_135.sh /path/to/riscv-sequential-gate /path/to/icarus-dist/usr
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TOOLS=$(realpath "${1:?path to native tools}")
I=$(realpath "${2:?path to Icarus installation}")
export PLATFORM="$TOOLS/physical/platform"
BASE=$(mktemp -d)
echo "Evidence directory: $BASE"
cd "$HERE"
echo "45daea1db6da95da08cf3069278461e64f4dfabd5406324c36f9abd2e36811ef  RISC_V_750Resize_Native_Candidate.tar.gz" | sha256sum --check
echo "db99ba7ba1a6b404f65d1ad81c6f15f641543bf235c495674e54706327abe071  RISC_V_PCFront_Native_Route.tar.gz" | sha256sum --check
mkdir -p "$BASE/asic" "$BASE/fpga"
tar xzf RISC_V_750Resize_Native_Candidate.tar.gz -C "$BASE/asic"
tar xzf RISC_V_PCFront_Native_Route.tar.gz -C "$BASE/fpga"
cd "$BASE/asic/timing750_resize"
"$TOOLS/physical/openroad.sh" -exit "$HERE/splitmem/timing747/final_747.tcl" >native_747.log 2>&1
grep -A1 ELECTRICAL_VIOLATORS_BEGIN native_747.log
grep 'slack (MET)' native_747.log
grep -q '0.000301.*slack (MET)' native_747.log
grep -q '0.004060.*slack (MET)' native_747.log
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o "$BASE/asic/regression.vvp" electrical_eco.v "$TOOLS/physical/cell_sim.v" "$HERE/mapped_tb.v"
cd "$HERE"
"$I/bin/vvp" "$BASE/asic/regression.vvp" | tee "$BASE/asic/mapped_regression.log"
grep -q 'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=6313' "$BASE/asic/mapped_regression.log"
cd "$BASE/fpga"
mkdir -p replay; cd replay
printf 'create_clock -name clk -period 7.407407407407407 [get_ports clk]\n' > target.sdc
"$TOOLS/fpga/xc7/bin/nextpnr-xilinx" --device xc7z020clg400-1 --json ../wrapped.json -o xdc="$HERE/fixed.xdc" --sdc target.sdc --freq 135 --threads 2 --seed 3 --placer-heap-timingweight 10 --placer-heap-critexp 2 --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm > native_135.log 2>&1
echo "e300b4a125c7e97643d9ec59db75f2132e7c76482fbde5e03e1b3175a63aff3f  routed.fasm" | sha256sum --check
echo "PASS native 747 MHz ASIC + strict 135 MHz FPGA replay"
