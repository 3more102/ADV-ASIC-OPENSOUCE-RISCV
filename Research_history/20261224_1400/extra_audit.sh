#!/usr/bin/env bash
set -euo pipefail
P=<ARCHIVE_ROOT>
W=<RUN_DIR>
D=$(realpath "$1");cd "$D"
S="$P/ASIC/asap7_output_resize_2537"; T="$P/ASIC/asap7_route_preserving_2500"
OR=<WORKSPACE>/riscv-sequential-gate/physical/openroad.sh
test "$(cat route.exit)" = 0;test ! -s routed.drc
cp "$S/"{check_direct.tcl,audit_constants_asap7.tcl,hold_all.tcl,bind_all.tcl,asap7_SEQ_for_icarus.v,derive_vt_models_indexed.py} .
ln -sf routed.v target.v
python derive_vt_models_indexed.py >model_contract.log 2>&1;echo $? >model_contract.exit
"$OR" -exit check_direct.tcl >direct.log 2>&1;echo $? >direct.exit
test ! -s supplemental_drc.txt
"$OR" -exit audit_constants_asap7.tcl >constants.log 2>&1;echo $? >constants.exit
for c in SS FF;do CORNER=$c CORNER_LIB_DIR="$W/models/$c" "$OR" -exit bind_all.tcl >bind_$c.log 2>&1;echo $? >bind_$c.exit;done
CORNER=FF CORNER_LIB_DIR="$W/models/FF" "$OR" -exit hold_all.tcl >hold_all.log 2>&1;echo $? >hold_all.exit
M="$P/Research_history/20261223_1830/ASAP7_pilot/platform/verilog/stdcell"
IVL=<RUN_DIR>/ivl/usr/bin;BS=<RUN_DIR>/ivl/usr/lib/x86_64-linux-gnu/ivl
ln -sf "$P/tests/vectors.hex" vectors.hex
"$IVL/iverilog" -B "$BS" -g2012 -s tb -Ptb.PIPE=2 -o final.vvp routed.v "$M"/asap7sc7p5t_{AO,OA,INVBUF,SIMPLE}_RVT_TT_*.v asap7_SEQ_for_icarus.v VT_functional_aliases.v "$T/mapped_state_tb.v" >compile.log 2>&1
"$IVL/vvp" -M "$BS" final.vvp >mapped.log 2>&1;echo $? >mapped.exit
grep -q 'register_values_checked=50016' mapped.log
rm final.vvp
python - "$S" <<'PY'
import re,sys,json
from pathlib import Path
S=Path(sys.argv[1]);D=Path('.')
def parsed(s):return {m[1]:(m[0],tuple(sorted(re.findall(r'\.([^\s(]+)\s*\(\s*([^)]*?)\s*\)',m[2])))) for m in re.findall(r'(?ms)^\s*(\w+_ASAP7_75t_\w+)\s+(\\?[^\s(]+)\s*\((.*?)\);',s)}
a=parsed((S/'routed.v').read_text());b=parsed((D/'routed.v').read_text());assert len(a)==len(b)==8793 and set(a)==set(b)
chg=[(n,a[n][0],b[n][0]) for n in a if a[n]!=b[n]];assert len(chg)==2 and all(a[n][1]==b[n][1] and n in ('clkbuf_leaf_49_clk','clkbuf_leaf_65_clk') for n,_,_ in chg)
def defs(s):
 c=s.split('\nCOMPONENTS ')[1].split('\nEND COMPONENTS')[0]
 return {n:(m,xy,o) for n,m,xy,o in re.findall(r'(?m)^\s*- (\S+) (\S+).*?\+ (?:PLACED|FIXED) \( (\d+ \d+) \) (\S+)',c)},s.split('\nPINS ')[1].split('\nEND PINS')[0]
a1,p1=defs((S/'routed.def').read_text());b1,p2=defs((D/'routed.def').read_text());assert len(a1)==len(b1)==8793 and set(a1)==set(b1) and p1==p2
changed=[n for n in a1 if a1[n]!=b1[n]]
x={'instances':len(a),'exact_unchanged_pin_connectivity':True,'changed_masters':chg,'pin_section_exact':True,'changed_placed_instances':len(changed),'changed_placements':[{'inst':n,'before':a1[n],'after':b1[n]}for n in changed]}
Path('physical_contract.json').write_text(json.dumps(x,indent=2));print(x)
PY
echo 'PASS native mapped and supplemental physical checks'
