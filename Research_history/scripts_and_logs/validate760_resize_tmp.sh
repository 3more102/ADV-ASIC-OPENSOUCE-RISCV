#!/bin/bash
set -euo pipefail
P=/workspace/scratch/28f8c030598d/riscv-sequential-gate/physical; export PLATFORM=$P/platform; I=/workspace/scratch/28f8c030598d/rtl-work/icarus-dist/usr; Q=splitmem/timing760_resize
n=0; while ! test -s "$Q/optimize.exit"; do sleep 3; n=$((n+1)); (( n < 250 )) || exit 2; done
[ "$(cat "$Q/optimize.exit")" = 0 ] || exit 3
sed 's@../flow.sdc@../../flow.sdc@' timing_check.tcl > "$Q/timing_check_retry.tcl"
sed 's/{550 560 570 575 580 582 583 584 585 600}/{585 600 625 630 632 635 638 639 640 641 642 643 644 645 646 648 650 655 660 665 670 675 680 690 695 700 705 710 715 720 725 730 735 740 745 750 755 760 765 770}/' frequency_fast_refine.tcl > "$Q/freq_retry.tcl"
(cd "$Q"; MODE=electrical_eco "$P/openroad.sh" -exit timing_check_retry.tcl > electrical_eco.audit.log 2>&1; MODE=electrical_eco "$P/openroad.sh" -exit freq_retry.tcl > electrical_eco.freq.log 2>&1; DB=electrical_eco.odb OUT=electrical_eco_layout.csv "$P/openroad.sh" -exit ../../layout.tcl > electrical_eco.layout.log 2>&1; DB=electrical_eco.odb "$P/openroad.sh" -exit ../../audit_constants.tcl > electrical_eco.constants.log 2>&1)
F=$(python - <<'PY'
from pathlib import Path
import re
s=Path('splitmem/timing760_resize/electrical_eco.freq.log').read_text(); rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',s)];print(int(max(r for r in rows if min(r[1:3])>=0 and r[3]==0)[0]))
PY
)
sed "s/set freq 585/set freq $F/" fast/eco_retry/final_electrical_check.tcl > "$Q/final_electrical_check.tcl"; (cd "$Q"; "$P/openroad.sh" -exit final_electrical_check.tcl > electrical_eco.final_electrical.log 2>&1)
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o "$Q/electrical_eco.vvp" "$Q/electrical_eco.v" "$P/cell_sim.v" mapped_tb.v > "$Q/electrical_eco.compile.log" 2>&1; "$I/bin/vvp" "$Q/electrical_eco.vvp" > "$Q/electrical_eco.function.log"; rm "$Q/electrical_eco.vvp"
python - <<'PY'
from pathlib import Path
import re,json
p=Path('splitmem/timing760_resize');a=(p/'electrical_eco.audit.log').read_text();s=a.splitlines();i=next(i for i,x in enumerate(s) if re.search(r'Found \d+ unannotated drivers',x));j=next(i for i,x in enumerate(s) if 'partially unannotated drivers' in x);u={x.strip() for x in s[i+1:j] if x.strip()};q=set((p/'electrical_eco.unloaded.txt').read_text().splitlines());unloaded=(not u-q);constants=(p/'electrical_eco.constants.log').read_text();cert=(p/'electrical_eco.final_electrical.log').read_text();func=(p/'electrical_eco.function.log').read_text();freq=(p/'electrical_eco.freq.log').read_text();rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',freq)];r=max(r for r in rows if min(r[1:3])>=0 and r[3]==0);slack=re.findall(r'worst slack ([\d.-]+)',a);area=float(re.search(r'Design area (\d+)',a).group(1));drc=(p/'electrical_eco.drc').stat().st_size==0;electrical='ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in cert;accepted=(drc and electrical and unloaded and 'Found 0 partially' in a and constants.count('LOGIC0_X1/Z')==2 and func.startswith('PASS') and all(float(x)>=0 for x in slack) and max(x[0] for x in rows)>r[0]);data={'accepted':accepted,'name':'SplitMem timing760_resize ECO','peak':int(r[0]),'setup':r[1],'hold':r[2],'area':area,'drc':0 if drc else -1,'electrical':0 if electrical else -1,'setup300':float(slack[0]),'hold300':float(slack[1]),'unannotated':len(u),'unloaded_proven':unloaded,'constants':constants,'func':func,'rows':rows};Path('splitmem/timing760_resize/accepted_physical.json').write_text(json.dumps(data,indent=2));print(data)
PY
