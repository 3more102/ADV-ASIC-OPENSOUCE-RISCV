from pathlib import Path
import re,json,sys
P=Path(sys.argv[1]);D=Path(__file__).resolve().parent;B=P/'ASIC/asap7_margin_2517_2pct'
changes=re.findall(r'^(?:SS_PATH_VT|FF_HOLD_VT) (\S+) (\S+) (\S+)',(D/'swap.log').read_text(),re.M)
assert len(changes)==53 and len({x[0] for x in changes})==53
a=(B/'routed.def').read_text();b=(D/'routed.def').read_text();av=(B/'routed.v').read_text();bv=(D/'routed.v').read_text()
for n,old,new in changes:
 assert a.count(f'- {n} {old} ')==1 and av.count(f'{old} {n} (')==1
 assert old.rsplit('_',1)[0]==new.rsplit('_',1)[0]
 a=a.replace(f'- {n} {old} ',f'- {n} {new} ');av=av.replace(f'{old} {n} (',f'{new} {n} (')
assert a==b and av==bv
print('PASS full DEF and Verilog exact except 53 same-family VT masters')
