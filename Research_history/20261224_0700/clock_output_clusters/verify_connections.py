from pathlib import Path
import re,json
D=Path(__file__).resolve().parent
def parse(f):
 s=f.read_text();cells={}
 for m in re.finditer(r'^\s*(\w+_ASAP7_75t_\w+)\s+(\S+)\s*\((.*?)\);',s,re.M|re.S):
  t,n,p=m.groups();d=dict(re.findall(r'\.(\w+)\(([^)]*)\)',p))
  assert n not in cells;cells[n]=(t,d)
 return cells
B=Path('<ARCHIVE_ROOT>/ASIC/asap7_leaf_rebalance_2532/routed.v')
a=parse(B); b=parse(D/'changed_global.v')
plans=json.loads((D/'cluster_plan.json').read_text());new={p['name'] for p in plans}
assert set(b)-set(a)==new and not set(a)-set(b)
moved={}
for p in plans:
 n=p['name'];up=a[p['parent']][1]['Y'];net=n+'_net';assert b[n]==(p['master'],{'A':up,'Y':net}),(n,b[n])
 for r in p['sinks']:
  k=r['instance'];t,ports=a[k]; assert k not in moved
  assert ports['CLK']==a[r['leaf']][1]['Y']
  expect=ports.copy();expect['CLK']=net
  assert b[k]==(t,expect),(k,b[k],expect);moved[k]=net
assert len(moved)==102
for k in a:
 if k not in moved:assert a[k]==b[k],k
print('PASS',len(a),'existing cells,',len(new),'new clock-only buffers, exactly',len(moved),'output DFF clock reconnections; all D/Q and other connections unchanged')
