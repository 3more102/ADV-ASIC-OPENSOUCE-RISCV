#!/bin/bash
set -euo pipefail
W=/workspace/scratch/28f8c030598d/riscv-own
P="$W/../riscv-sequential-gate/physical"; export PLATFORM="$P/platform"
cd "${1:?native candidate directory}"; CYCLES="${2:?expected mapped cycles}"
while ! test -s refine.exit;do sleep 5;done
test "$(cat refine.exit)" = 0
cat >native_capture.tcl <<'TCL'
read_liberty $::env(PLATFORM)/lib/NangateOpenCellLibrary_typical.lib
read_db carry1000.odb
save_image -area {0 0 250 250} -width 1600 openroad_native_route.png
save_image -area {90 90 125 125} -width 1200 openroad_native_detail.png
exit
TCL
QT_QPA_PLATFORM=offscreen XDG_CACHE_HOME=/tmp timeout 60 "$P/openroad.sh" -gui -exit native_capture.tcl >native_capture.log 2>&1
echo $? >native_capture.exit
sed 's/electrical_eco\./carry1000./g;s@../../flow.sdc@../flow.sdc@' "$W/power_common300.tcl" >power_common300.tcl
"$P/openroad.sh" -exit power_common300.tcl >power_common300.log 2>&1
python "$W/confirm_generic_carry.py" "$PWD" "$CYCLES" >confirmed.log
echo 0 >confirmed.exit
