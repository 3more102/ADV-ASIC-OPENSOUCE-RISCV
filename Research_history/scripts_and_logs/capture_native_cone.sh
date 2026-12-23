#!/bin/bash
set -euo pipefail
W=/workspace/scratch/28f8c030598d/riscv-own
P="$W/../riscv-sequential-gate/physical";export PLATFORM="$P/platform"
cd "${1:?accepted native route directory}"
EP=$(sed -n 's/^Endpoint: \([^ ]*\) .*/\1/p' carry1000.final_peak.log|head -1)
test -n "$EP"
sed '/puts "ELECTRICAL_VIOLATORS_BEGIN"/,$d' final_peak.tcl >native_cone.tcl
printf 'display_timing_cone %s/D -fanin\nsave_image -area {0 0 250 250} -width 1400 native_timing_cone.png\nexit\n' "$EP" >>native_cone.tcl
QT_QPA_PLATFORM=offscreen XDG_CACHE_HOME=/tmp timeout 120 "$P/openroad.sh" -gui -exit native_cone.tcl >native_cone.log 2>&1
test -s native_timing_cone.png
