import re,json,collections,statistics
from pathlib import Path
s=Path('ports.log').read_text();rows=[]
for m in re.finditer(r'^OUT_PORT (\S+) (\S+) (\d+) (\d+) (\S+) (\S+) (\S+)(.*?)(?=^OUT_PORT|\Z)',s,re.M|re.S):
 a=list(m.groups());sl=[float(x) for x in re.findall(r'^\s*([-\d.]+)\s+slack \(',a.pop(),re.M)]
 if len(sl)==2:rows.append({'port':a[0],'instance':a[1],'x':int(a[2]),'y':int(a[3]),'leaf':a[4],'parent':a[5],'upstream':a[6],'setup':sl[0],'hold':sl[1]})
assert len(rows)==102 and len({r['instance'] for r in rows})==102
groups=collections.defaultdict(list)
for r in rows:groups[r['parent']].append(r)
plans=[]
for parent,rs in sorted(groups.items()):
 rs.sort(key=lambda r:(r['x'],r['y']))
 # Local clusters; split large groups evenly, keeping ≤8 physical output sinks.
 k=(len(rs)+7)//8;size=(len(rs)+k-1)//k
 for i in range(0,len(rs),size):
  sub=rs[i:i+size];j=len(plans)
  x=round(statistics.median(r['x'] for r in sub)/54)*54
  y=round(statistics.median(r['y'] for r in sub)/270)*270
  master='BUFx8_ASAP7_75t_SL' if len(sub)>=5 else 'BUFx4_ASAP7_75t_SL'
  plans.append({'name':f'out_clock_local_{j}','master':master,'parent':parent,'x':x,'y':y,'sinks':sub})
Path('cluster_plan.json').write_text(json.dumps(plans,indent=2))
Path('clusters.tcl').write_text('\n'.join('local_output_clock '+p['name']+' '+p['master']+' '+p['parent']+' '+str(p['x'])+' '+str(p['y'])+' {'+' '.join(r['instance'] for r in p['sinks'])+'}' for p in plans)+'\n')
print(len(plans),'new leaf buffers;',sum(len(p['sinks']) for p in plans),'output FFs')
