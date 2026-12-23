#!/bin/bash
set -euo pipefail
P=$(realpath ../riscv-sequential-gate/physical); export PLATFORM=$P/platform
v=$1;mode=$2
cd "$v"
while ! ([ -s "$mode.spef" ] && [ -s "$mode.setup.rpt" ] && grep -q 'tns' "$mode.log"); do
 if [ -f "$mode.log" ] && grep -q '^\[ERROR' "$mode.log"; then exit 2; fi
 sleep 2
done
MODE="$mode" "$P/openroad.sh" -exit ../frequency.tcl > "$mode.freq.log" 2>&1
