#!/bin/bash
set -euo pipefail
cd /tmp/asic_decode_readyclone
O=/workspace/scratch/28f8c030598d/riscv-sequential-gate/physical/openroad.sh
for i in $(seq 1 120); do [ -f route.exit ] && break; sleep 10; done
[ "$(cat route.exit)" = 0 ]
"$O" -exit freq_scan.tcl >freq_scan.log 2>&1
python - <<'PY'
import re
s=open('freq_scan.log').read();r=re.findall(r'FREQUENCY (\d+)\s+worst slack ([-.\d]+)\s+worst slack ([-.\d]+)\s+tns ([-.\d]+)',s)
print('FREQ_SCAN',r);passf=[int(f) for f,u,h,t in r if float(u)>=0 and float(h)>=0 and float(t)>=0];print('highest_pass',max(passf,default=0));open('highest_pass.txt','w').write(str(max(passf,default=0))+'\n')
PY
f=$(cat highest_pass.txt)
if [ "$f" -gt 2372 ]; then
  "$O" -exit check_direct.tcl >direct_drc.log 2>&1
  SDC_FILE=flow.sdc FREQ_MHZ="$f" "$O" -exit audit_routed.tcl >"audit_$f.log" 2>&1
  "$O" -exit audit_geometry.tcl >geometry.log 2>&1
  IV=/tmp/riscv_tools_iverilog/usr/bin/iverilog; VVP=/tmp/riscv_tools_iverilog/usr/bin/vvp; B=/tmp/riscv_tools_iverilog/usr/lib/x86_64-linux-gnu/ivl; M=platform/verilog/stdcell
  "$IV" -B "$B" -g2012 -s tb -Ptb.PIPE=2 -o routed_mapped.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v mapped_state_tb.v >routed.compile.log 2>&1
  "$VVP" routed_mapped.vvp >routed_mapped.log 2>&1
fi
