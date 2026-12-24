#!/usr/bin/env bash
set -euo pipefail
P=$(cd "$(dirname "$0")/../.." && pwd)
: "${NEXTPNR:=nextpnr-xilinx}" "${IVERILOG:=iverilog}" "${VVP:=vvp}"
D=$(mktemp -d);cd "$D"
N="$P/Research_history/20261224_1400/fpga_anchor_critical_chain"
cp "$N/derive_anchor.py" .
python derive_anchor.py "$P"
mkdir router_target197;cd router_target197;cp "$N/router_target197/target.sdc" .
set +e
"$NEXTPNR" --device xc7z020clg400-1 --json ../anchored.json -o "xdc=$P/Constraints/fixed.xdc" --sdc target.sdc --freq 197 --threads 2 --seed 2 --placer-heap-timingweight 45 --placer-heap-critexp 4 --tmg-ripup --router2-alt-weights --router2-slack-order --report report.json --detailed-timing-report --write routed.json -o fasm=routed.fasm --sdf routed.sdf >run.log 2>&1
rc=$?;set -e;test "$rc" = 1
PYTHONPATH="$P/Scripts" python - "$N" <<'PY'
from pathlib import Path
import sys,json
from audit_fpga import audit
n=Path(sys.argv[1]);assert audit(Path.cwd())==json.loads((n/'router_target197/audit.json').read_text())
a=json.loads(Path('../anchor_contract.json').read_text())['anchors'];r=json.loads(Path('routed.json').read_text())['modules']['top']['cells']
assert all(r['u.'+k]['attributes']['NEXTPNR_BEL']==v['new'] for k,v in a.items())
PY
ln -s "$P/tests/vectors.hex" vectors.hex
args=();vp=();if [[ -n ${IVL_BASE:-} ]];then args=(-B "$IVL_BASE");vp=(-M "$IVL_BASE");fi
"$IVERILOG" "${args[@]}" -g2012 -DMAPPED -s tb -o mapped.vvp "$P/Technology/Xilinx/cells_sim.v" "$P/FPGA/spec_capture/wrapped.v" "$P/FPGA/spec_capture/fpga_mapped_state_tb.v"
"$VVP" "${vp[@]}" mapped.vvp | tee mapped.log
grep -q 'register_values_checked=50016' mapped.log
echo "PASS reproducibility of rejected anchored placement; not timing closure"
