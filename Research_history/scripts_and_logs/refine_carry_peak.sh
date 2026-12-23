#!/bin/bash
set -euo pipefail
W=/workspace/scratch/28f8c030598d/riscv-own
P="$W/../riscv-sequential-gate/physical"; export PLATFORM="$P/platform"
cd "${1:?native directory}"
while ! test -s validation.exit;do sleep 5;done
test "$(cat validation.exit)" = 0
python - <<'PY'
from pathlib import Path
import json,re
p=Path('accepted_physical.json');a=json.loads(p.read_text())
if not a['accepted']:raise SystemExit('not electrically/physically accepted')
rows=a['rows'];r=a['peak'];higher=min(x[0] for x in rows if x[0]>r and (min(x[1:3])<0 or x[3]!=0))
seq=' '.join(str(x) for x in range(r,int(higher)+1))
s=Path('freq.tcl').read_text();s=re.sub(r'foreach freq \{[^}]+\}',f'foreach freq {{{seq}}}',s);Path('freq_fine.tcl').write_text(s)
PY
MODE=carry1000 "$P/openroad.sh" -exit freq_fine.tcl >carry1000.freq_fine.log 2>&1
F=$(python - <<'PY'
import json,re
from pathlib import Path
a=json.loads(Path('accepted_physical.json').read_text())
r=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',Path('carry1000.freq_fine.log').read_text())]
g=max(x for x in r if min(x[1:3])>=0 and x[3]==0)
d={x[0]:tuple(x) for x in a['rows']};d.update({x[0]:x for x in r});a.update(peak=int(g[0]),setup=g[1],hold=g[2],rows=sorted(d.values()))
Path('accepted_fine.json').write_text(json.dumps(a,indent=2));print(int(g[0]))
PY
)
sed -e "s/set freq 747/set freq $F/" -e 's/electrical_eco\./carry1000./g' "$W/splitmem/timing747/final_747.tcl" >final_peak.tcl
"$P/openroad.sh" -exit final_peak.tcl >carry1000.final_peak.log 2>&1
grep -A1 ELECTRICAL_VIOLATORS_BEGIN carry1000.final_peak.log
grep 'slack (MET)' carry1000.final_peak.log
