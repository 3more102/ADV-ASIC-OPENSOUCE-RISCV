#!/bin/bash
# Recheck a released extracted ASIC candidate without changing its constraints.
# Args: native tarball, public evidence JSON, native tools directory, Icarus root
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); ARCH=$(realpath "${1:?native tarball}"); EVID=$(realpath "${2:?evidence JSON}"); TOOLS=$(realpath "${3:?native tools}"); I=$(realpath "${4:?Icarus}")
export PLATFORM="$TOOLS/physical/platform"
python - "$ARCH" "$EVID" <<'PY'
import sys,json,hashlib
from pathlib import Path
a,e=map(Path,sys.argv[1:]); j=json.loads(e.read_text())
assert hashlib.sha256(a.read_bytes()).hexdigest()==j['native_archive_sha256']
assert j['accepted'] and j['drc']==0 and j['electrical']==0
print("PASS original archive SHA-256")
PY
B=$(mktemp -d); mkdir "$B/route"; echo "Replay outputs: $B"; tar xzf "$ARCH" -C "$B/route"; cp "$HERE/flow.sdc" "$B/flow.sdc"; cd "$B/route"
F=$(python -c "import json;print(json.load(open('$EVID'))['peak'])")
python - "$EVID" <<'PY'
import sys,json,hashlib
from pathlib import Path
j=json.load(open(sys.argv[1]))
for f in ('carry1000.odb','carry1000.spef','carry1000.v'):
 assert hashlib.sha256(Path(f).read_bytes()).hexdigest()==j['sha256'][f]
assert Path('carry1000.drc').stat().st_size==0
print("PASS exact ODB, SPEF, netlist and original DRT evidence")
PY
for f in 1000 "$F" "$((F+1))";do
 sed "s/set freq $F/set freq $f/" final_peak.tcl >"replay_${f}.tcl"
 "$TOOLS/physical/openroad.sh" -exit "replay_${f}.tcl" >"replay_${f}.log" 2>&1
 grep 'slack (' "replay_${f}.log"
done
python - "$EVID" <<'PY'
from pathlib import Path
import sys,re,json
j=json.load(open(sys.argv[1])); f=j['peak'];rows={int(r[0]):r for r in j['rows']}
for k in (1000,f,f+1):
 s=Path(f'replay_{k}.log').read_text()
 sl=[float(x) for x in re.findall(r'([\d.-]+)\s+slack \((?:MET|VIOLATED)\)',s)]
 assert len(sl)==2 and all(abs(sl[i]-rows[k][i+1])<1.1e-6 for i in range(2)),(k,sl,rows[k])
 if k<=f:assert min(sl)>=0 and 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
 else:assert min(sl)<0
print("PASS exact accepted timing, next 1 MHz boundary fails")
PY
MODE=carry1000 "$TOOLS/physical/openroad.sh" -exit "$HERE/timing_check.tcl" >replay_audit.log 2>&1
DB=carry1000.odb "$TOOLS/physical/openroad.sh" -exit "$HERE/audit_constants.tcl" >replay_constants.log 2>&1
python - <<'PY'
from pathlib import Path
import re
s=Path('replay_audit.log').read_text().splitlines();i=next(i for i,x in enumerate(s)if re.search('Found [0-9]+ unannotated drivers',x));j=next(i for i,x in enumerate(s)if 'partially unannotated drivers' in x)
u={x.strip() for x in s[i+1:j] if x.strip()};q=set(Path('carry1000.unloaded.txt').read_text().splitlines())
assert not u-q and 'Found 0 partially unannotated drivers.' in s
assert Path('replay_constants.log').read_text().count('LOGIC0_X1/Z')==2
for n in re.findall(r'There are (\d+) unconstrained endpoints','\n'.join(s)):assert n=='2'
print("PASS unloaded parasitics:",len(u))
PY
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o replay.vvp carry1000.v "$TOOLS/physical/cell_sim.v" mapped_longer_tb.v
cp "$HERE/vectors.hex" .
"$I/bin/vvp" replay.vvp | tee replay_function.log
C=$(python -c "import json;print(json.load(open('$EVID'))['cycles'])")
grep -q "PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=$C" replay_function.log
echo "PASS ${F} MHz native extracted timing and mapped replay"
