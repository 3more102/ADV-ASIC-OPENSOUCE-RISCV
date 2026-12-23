#!/bin/bash
set -euo pipefail
ARCH=$(realpath "$1"); EV=$(realpath "$2"); PLATFORM=$(realpath "$3"); P=$(realpath "$4"); I=$(realpath "$5"); W=$(realpath "$6")
python - "$ARCH" "$EV" <<'PY'
import sys,json,hashlib,pathlib
a=pathlib.Path(sys.argv[1]);e=json.load(open(sys.argv[2]));assert hashlib.sha256(a.read_bytes()).hexdigest()==e['archive_sha256'];print('PASS original archive SHA-256')
PY
D=$(mktemp -d /tmp/asap7_replay.XXXXXX);echo "Replay $D";tar xzf "$ARCH" -C "$D";ln -s "$PLATFORM" "$D/platform";cd "$D"
python - "$EV" <<'PY'
import json,hashlib,sys,pathlib
j=json.load(open(sys.argv[1]))
for n,h in j['sha256'].items():assert hashlib.sha256(pathlib.Path(n).read_bytes()).hexdigest()==h,n
assert pathlib.Path('routed.drc').stat().st_size==0
print('PASS exact ODB/SPEF/Verilog/DRT and image files')
PY
for f in 1979 1980;do SDC_FILE=flow_1800.sdc FREQ_MHZ=$f "$P/openroad.sh" -exit audit_routed.tcl >"audit_$f.replay.log" 2>&1; grep -E 'worst slack|tns |Found .*unannotated' "audit_$f.replay.log";done
"$P/openroad.sh" -exit audit_constants_asap7.tcl >ties_replay.log 2>&1
python - "$EV" <<'PY'
import json,sys,re
from pathlib import Path
e=json.load(open(sys.argv[1]));rows={int(x[0]):x for x in e['rows']}
for f in (1979,1980):
 s=Path(f'audit_{f}.replay.log').read_text();a=[float(x) for x in re.findall(r'worst slack ([\d.-]+)',s)]; assert len(a)==2 and all(abs(a[i]-rows[f][i+1])<0.001 for i in range(2)),(f,a)
 if f==1979:assert min(a)>0 and 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
 else:assert a[0]<0
 lines=s.splitlines();i=next(i for i,x in enumerate(lines)if re.search('Found [0-9]+ unannotated drivers',x));j=next(i for i,x in enumerate(lines)if 'partially unannotated drivers' in x);u={x.strip() for x in lines[i+1:j] if x.strip()};q=set(Path('routed.unloaded.txt').read_text().splitlines());assert len(u)==76 and not u-q and 'Found 0 partially unannotated drivers.' in s
 assert re.search(r'There are 2 unconstrained endpoints\.\n  mem_addr\[0\]\n  mem_addr\[1\]',s)
ties=Path('ties_replay.log').read_text();assert len(re.findall(r'^TIED_OUTPUT .*TIELOx1_ASAP7_75t_R L',ties,re.M))==2
print('PASS exact timing boundary, 76 unloaded drivers, zero partial, two tied outputs, zero electrical violations at peak')
PY
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o replay.vvp routed.v "$PLATFORM"/verilog/stdcell/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v "$PLATFORM"/verilog/stdcell/dff.v mapped_longer_tb.v
cd "$W";"$I/bin/vvp" "$D/replay.vvp" >"$D/function.log";cat "$D/function.log";grep -q '^PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=16065' "$D/function.log";echo 'PASS 1979MHz ASAP7 independent extracted timing and mapped functional replay'
