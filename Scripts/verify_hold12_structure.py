import re,json,sys
from pathlib import Path
A=Path(sys.argv[1]);B=Path(sys.argv[2])
def parse(s):
 return {m[1]:(m[0],dict(re.findall(r'\.([^\s(]+)\s*\(\s*([^)]*?)\s*\)',m[2]))) for m in re.findall(r'(?ms)^\s*(\w+_ASAP7_75t_\w+)\s+(\\?[^\s(]+)\s*\((.*?)\);',s)}
a=parse((A/'routed.v').read_text());b=parse((B/'routed.v').read_text())
assert len(a)==8793 and len(b)==8805
assert set(a)<set(b) and set(b)-set(a)=={f'hold_local_d{i}' for i in range(1,13)}
names='_11007_ _11499_ _11342_ _11492_ _11498_ _11357_ _11046_ _11376_ _11014_ _11006_ _11030_ _12057_'.split()
changes=[]
for i,n in enumerate(names,1):
 k=f'hold_local_d{i}';typ,pins=b[k];assert typ=='BUFx2_ASAP7_75t_R' and set(pins)=={'A','Y'}
 assert a[n][0]==b[n][0] and a[n][1]['D']==pins['A'] and b[n][1]['D']==pins['Y']
 uses=[(inst,pin) for inst,(_,p) in b.items() for pin,net in p.items() if net==pins['Y']]
 assert sorted(uses)==sorted([(k,'Y'),(n,'D')]),uses
 changes.append({'buffer':k,'endpoint':n,'old_net':pins['A'],'new_net':pins['Y']})
 b[n][1]['D']=pins['A'];del b[k]
assert a==b,'logical inverse failed'
def defs(s):
 c=s.split('\nCOMPONENTS ')[1].split('\nEND COMPONENTS')[0]
 return {n:(m,xy,o) for n,m,xy,o in re.findall(r'(?m)^\s*- (\S+) (\S+).*?\+ (?:PLACED|FIXED) \( (\d+ \d+) \) (\S+)',c)},s.split('\nPINS ')[1].split('\nEND PINS')[0]
x,p=defs((A/'routed.def').read_text());y,q=defs((B/'routed.def').read_text())
assert len(x)==8793 and len(y)==8805 and set(x)<set(y) and p==q
moved=[n for n in x if x[n]!=y[n]]
assert all(x[n][0]==y[n][0] for n in moved)
out={'base_instances':8793,'new_instances':8805,'pin_section_exact':True,'exact_collapsed_connectivity':True,'inserted':changes,'moved_existing':[{'instance':n,'before':x[n],'after':y[n]} for n in moved]}
(B/'structure_contract.json').write_text(json.dumps(out,indent=2))
print('PASS exact logical buffer-collapse inverse, 12 single-pin non-inverting insertions, fixed pin section; existing moved',len(moved))
