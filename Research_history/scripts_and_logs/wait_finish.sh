#!/bin/bash
set -euo pipefail
P=$(realpath ../riscv-sequential-gate/physical); export PLATFORM=$P/platform
v=$1; mode=$2
cd "$v"
while ! ([ -e common.odb ] && [ common.odb -nt mapped_tie.v ] && grep -q 'worst slack' prepare.log); do
 if grep -q '^\[ERROR' prepare.log; then tail -15 prepare.log; exit 2; fi
 sleep 2
done
MODE="$mode" "$P/openroad.sh" -exit ../finish.tcl > "$mode.log" 2>&1
