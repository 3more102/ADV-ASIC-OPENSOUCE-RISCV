#!/bin/bash
# Recheck the exact released independent 1.204 GHz typical-corner ASIC artifact.
# Usage: bash reproduce_native_1204.sh /path/to/RISC_V_1204MHz_Native_Route.tar.gz /path/to/riscv-sequential-gate /path/to/icarus-dist/usr
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
ARCH=$(realpath "${1:?native tarball}")
TOOLS=$(realpath "${2:?native tools}")
I=$(realpath "${3:?Icarus}")
export PLATFORM="$TOOLS/physical/platform"
echo "d374cfb735115ace54bd2a71dc1ec43189b019a050edaaed8452096886107168  $ARCH" |sha256sum --check
B=$(mktemp -d);mkdir "$B/route";echo "Replay outputs: $B";tar xzf "$ARCH" -C "$B/route"
cp "$HERE/flow.sdc" "$B/flow.sdc";cd "$B/route"
echo "c7b11b053556e4562e734b169793e63253bdfad7fdcd23465d86d190e30e60ec  carry1000.odb"|sha256sum --check
echo "1698641af57c9b6349de446ebd8ebf050b7bcb93479afe6979f5e9f36e917d74  carry1000.spef"|sha256sum --check
echo "11eaefe0685816a73f350ab778646cab76f89c7c7a3308e636d6f6b374486a27  carry1000.v"|sha256sum --check
test ! -s carry1000.drc
for f in 1000 1204 1205;do
 sed "s/set freq 1204/set freq $f/" final_peak.tcl >"replay_${f}.tcl"
 "$TOOLS/physical/openroad.sh" -exit "replay_${f}.tcl" >"replay_${f}.log" 2>&1
 grep -A1 ELECTRICAL_VIOLATORS_BEGIN "replay_${f}.log"
 grep 'slack (' "replay_${f}.log"
done
grep -q '0.170010.*slack (MET)' replay_1000.log
grep -q '0.000575.*slack (MET)' replay_1204.log
grep -q '0.024528.*slack (MET)' replay_1204.log
grep -q -- '-0.000115.*slack (VIOLATED)' replay_1205.log
MODE=carry1000 "$TOOLS/physical/openroad.sh" -exit "$HERE/timing_check.tcl" >replay_audit.log 2>&1
DB=carry1000.odb "$TOOLS/physical/openroad.sh" -exit "$HERE/audit_constants.tcl" >replay_constants.log 2>&1
python - <<'PY'
from pathlib import Path
import re
s=Path('replay_audit.log').read_text().splitlines()
i=next(i for i,x in enumerate(s)if re.search('Found [0-9]+ unannotated drivers',x))
j=next(i for i,x in enumerate(s)if 'partially unannotated drivers' in x)
u={x.strip() for x in s[i+1:j] if x.strip()};q=set(Path('carry1000.unloaded.txt').read_text().splitlines())
assert not u-q and 'Found 0 partially unannotated drivers.' in s
assert Path('replay_constants.log').read_text().count('LOGIC0_X1/Z')==2
print('PASS independently checked unloaded parasitics:',len(u))
PY
"$I/bin/iverilog" -B "$I/lib/x86_64-linux-gnu/ivl" -g2012 -s tb -Ptb.PIPE=2 -o replay.vvp carry1000.v "$TOOLS/physical/cell_sim.v" mapped_longer_tb.v
cp "$HERE/vectors.hex" .
"$I/bin/vvp" replay.vvp | tee replay_function.log
grep -q 'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=12565' replay_function.log
echo "PASS 1.204 GHz native post-route replay; 1.205 GHz fails."
