#!/bin/bash
set -euo pipefail
W=/workspace/scratch/28f8c030598d/riscv-own
P="$W/../riscv-sequential-gate/physical"; export PLATFORM="$P/platform"
I="$W/../rtl-work/icarus-dist/usr"; cd /tmp/riscv-carry-bankselect/asic
while ! test -s carry1000.exit;do sleep 5;done
test "$(cat carry1000.exit)" = 0
MODE=carry1000 "$P/openroad.sh" -exit "$W/timing_check.tcl" >carry1000.audit.log 2>&1
sed 's/{550 560 570 575 580 582 583 584 585 600}/{700 725 750 760 780 800 820 840 850 860 880 900 920 940 950 960 970 980 990 995 1000 1005 1010 1020 1030 1050 1075 1100 1150 1200 1205 1210 1220 1230 1240 1250 1260 1275 1300 1350 1400 1450 1500 1550 1600}/' "$W/frequency_fast_refine.tcl" >freq.tcl
MODE=carry1000 "$P/openroad.sh" -exit freq.tcl >carry1000.freq.log 2>&1
F=$(python - <<'PY'
import re
from pathlib import Path
s=Path('carry1000.freq.log').read_text()
rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',s)]
good=[x for x in rows if min(x[1:3])>=0 and x[3]==0]
print(int(max(good)[0]) if good else 300)
PY
)
sed -e "s/set freq 747/set freq $F/" -e 's/electrical_eco\./carry1000./g' "$W/splitmem/timing747/final_747.tcl" >final_check.tcl
"$P/openroad.sh" -exit final_check.tcl >carry1000.final_electrical.log 2>&1
DB=carry1000.odb "$P/openroad.sh" -exit "$W/audit_constants.tcl" >carry1000.constants.log 2>&1
DB=carry1000.odb OUT=carry1000_layout.csv "$P/openroad.sh" -exit "$W/layout.tcl" >carry1000.layout.log 2>&1
sed 's/repeat(5) @(negedge clk); if(!fault/repeat(12) @(negedge clk); if(!fault/' "$W/mapped_tb.v" >mapped_longer_tb.v
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o carry1000.vvp carry1000.v "$P/cell_sim.v" mapped_longer_tb.v >carry1000.compile.log 2>&1
cp "$W/vectors.hex" vectors.hex
"$I/bin/vvp" carry1000.vvp >carry1000.function.log
python - <<'PY'
import re,json
from pathlib import Path
a=Path('carry1000.audit.log').read_text(); s=a.splitlines()
i=next(i for i,x in enumerate(s) if re.search('Found [0-9]+ unannotated drivers',x));j=next(i for i,x in enumerate(s) if 'partially unannotated drivers' in x)
u={x.strip() for x in s[i+1:j] if x.strip()}
q=set(Path('carry1000.unloaded.txt').read_text().splitlines())
c=Path('carry1000.constants.log').read_text(); e=Path('carry1000.final_electrical.log').read_text();fn=Path('carry1000.function.log').read_text()
rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',Path('carry1000.freq.log').read_text())];good=[x for x in rows if min(x[1:3])>=0 and x[3]==0]
r=max(good) if good else (0,-1,-1,-1);drc=Path('carry1000.drc').stat().st_size==0;el='ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in e;area=float(re.search(r'Design area (\d+)',a).group(1))
ok=bool(good and drc and el and not u-q and 'Found 0 partially' in a and c.count('LOGIC0_X1/Z')==2 and fn.startswith('PASS') and max(x[0] for x in rows)>r[0]);data=dict(accepted=ok,name='Four-byte carry pipeline + bank preselect and early onehot write',peak=int(r[0]),setup=r[1],hold=r[2],area=area,drc=0 if drc else -1,electrical=0 if el else -1,unannotated=len(u),unloaded_proven=not u-q,constants=c,func=fn,rows=rows);Path('accepted_physical.json').write_text(json.dumps(data,indent=2));print(data)
PY
