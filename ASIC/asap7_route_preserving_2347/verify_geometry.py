import re,hashlib,json
from pathlib import Path
r=Path('/tmp/RISCV_DATA_PACKAGE/ASIC/asap7_route_preserving_2195')
a=(r/'previous.def').read_text();b=Path('target.def').read_text()
def section(s,n):
 m=re.search(r'^'+n+r'\b.*?^END '+n+r'\b',s,re.M|re.S);assert m,n;return m.group()
def sha(x):return hashlib.sha256(x.encode()).hexdigest()
def normalize(s):return re.sub(r'(_ASAP7_75t)_(R|L|SL)\b',r'\1_VT',s)
h={}
for n in ('PINS','NETS'):
 x=section(a,n);y=section(b,n);assert x==y,n;h[n]=sha(x)
x=section(a,'COMPONENTS');y=section(b,'COMPONENTS');assert normalize(x)==normalize(y)
old=x.splitlines();new=y.splitlines();assert len(old)==len(new);changes=[[i,j] for i,j in zip(old,new) if i!=j];assert all(normalize(i)==normalize(j) and '_R ' in i for i,j in changes)
n0=(r/'target.v').read_text();n1=Path('target.v').read_text();assert normalize(n0)==normalize(n1)
out={'exact_pin_and_net_route_hashes':h,'exact_positions_orientations':True,'changed_masters':changes,'normalized_logic_sha256':sha(normalize(n1))}
Path('physical_identity.json').write_text(json.dumps(out,indent=2));print('PASS',len(changes),'VT-only cell changes, identical signal route and normalized netlist')
