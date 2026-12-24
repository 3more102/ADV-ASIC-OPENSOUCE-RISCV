import re,json,collections
from pathlib import Path
p=Path('<ARCHIVE_ROOT>/ASIC/asap7_hold12_2538')
s=(p/'routed.v').read_text(); ds=(p/'routed.def').read_text()
cells={m[1]:(m[0],dict(re.findall(r'\.([^\s(]+)\s*\(\s*([^)]*?)\s*\)',m[2]))) for m in re.findall(r'(?ms)^\s*(\w+_ASAP7_75t_\w+)\s+(\\?[^\s(]+)\s*\((.*?)\);',s)}
loc={n:(int(x),int(y)) for n,x,y in re.findall(r'(?m)^\s*- (\S+) \S+[^;]*?\+ (?:PLACED|FIXED) \( (\d+) (\d+) \)',ds)}
ports=set(re.findall(r'(?m)^\s*- (\S+) \+ NET',ds.split('\nPINS ')[1].split('\nEND PINS')[0]))
neg=set()
for line in (p/'hold_all.log').read_text().splitlines():
 if re.search(r'-\d+\.\d+\s*$',line):
  neg.update(re.findall(r'_\d+_',line))
# All targets remain on the existing three-level clock parent. No output FF is moved.
neg.update('_11007_ _11499_ _11342_ _11492_ _11498_ _11357_ _11046_ _11376_ _11014_ _11006_ _11030_ _12057_'.split())
src=(34,36,37,54,56);leaves={int(re.search(r'leaf_(\d+)',n)[1]):(n,t,z) for n,(t,z) in cells.items() if re.match(r'clkbuf_leaf_\d+_clk$',n)}
sinks={i:[k for k,(_,z) in cells.items() if z.get('CLK')==leaf[2]['Y']] for i,leaf in leaves.items()}
outputs={i:[k for k in ss if cells[k][1].get('Q') in ports] for i,ss in sinks.items()}
def dist(a,b):return sum(abs(x-y) for x,y in zip(a,b))
moves=[];counts=collections.Counter()
for i in src:
 a=leaves[i]
 targets=[j for j,b in leaves.items() if b[2]['A']==a[2]['A'] and j not in src and not outputs[j]]
 ranked=[]
 for k in sinks[i]:
  if k in outputs[i] or k in neg or k not in loc:continue
  for j in targets:
   delta=dist(loc[k],loc[leaves[j][0]])-dist(loc[k],loc[a[0]])
   ranked.append((delta,dist(loc[k],loc[leaves[j][0]]),k,j))
 used=set()
 for delta,d,k,j in sorted(ranked):
  if k in used or counts[j]>=8:continue
  # Bound physical separation by 2.5um (current DBU 4000/um); avoid excessive detours.
  if d>10000:continue
  moves.append({'source':i,'destination':j,'sink':k,'delta_dbu':delta,'new_distance_dbu':d,'old_clock':a[2]['Y'],'new_clock':leaves[j][2]['Y']})
  counts[j]+=1;used.add(k)
  if len(used)>=4:break
print(json.dumps({'moves':moves,'count_per_destination':dict(counts),'source_counts':dict(collections.Counter(z['source'] for z in moves)),'excluded_ff_negative':len(neg)},indent=2))
