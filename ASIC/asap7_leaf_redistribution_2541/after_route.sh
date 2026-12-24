#!/usr/bin/env bash
set -euo pipefail
W=<RUN_DIR>/leaf_redistribution; P=<ARCHIVE_ROOT>
cd "$W"
while [ ! -f route.exit ];do sleep 4;done
[ "$(cat route.exit)" = 0 ] || exit 11
[ ! -s routed.drc ] || exit 12
python verify_redistribution.py "$P/ASIC/asap7_hold12_2538" "$W" selection_wide.json routed.v routed.def
python - <<'PY'
from pathlib import Path
import re,json
s=Path('route.log').read_text();t={int(a):[float(b),float(c),float(d)]for a,b,c,d in re.findall(r'FREQUENCY (\d+)\nworst slack (-?[\d.]+)\nworst slack (-?[\d.]+)\ntns (-?[\d.]+)',s)}
print('TT ACTUAL',t)
Path('tt_native.json').write_text(json.dumps(t,indent=2))
assert t[2538][0]>=0 and (t[2538][1]>=0 or t[2539][0]>0), 'native setup worse; stop expensive acceptance'
PY
OR=<WORKSPACE>/riscv-sequential-gate/physical/openroad.sh
M=<RUN_DIR>/corners/models
for f in 2538 2539 2540 2542 2545 2550;do SDC_FILE=flow.sdc FREQ_MHZ=$f "$OR" -exit audit_routed.tcl >audit_$f.log 2>&1;echo $? >audit_$f.exit;done
for c in SS FF;do a=$c;[ "$c" != SS ]||a=SS_boundary
 CORNER=$c CORNER_LIB_DIR="$M/$c" "$OR" -exit audit_$a.tcl >audit_$a.log 2>&1;echo $? >audit_$a.exit
done
CORNER=FF CORNER_LIB_DIR="$M/FF" "$OR" -exit hold_all.tcl >hold_all.log 2>&1;echo $? >hold_all.exit
"$OR" -exit check_direct.tcl >direct.log 2>&1;echo $? >direct.exit
"$OR" -exit audit_constants_asap7.tcl >constants.log 2>&1;echo $? >constants.exit
