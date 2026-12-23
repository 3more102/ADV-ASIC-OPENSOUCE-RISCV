import re,json
from pathlib import Path
d=Path('.');s=(d/'filled.def').read_text()
marks=[(m.group(1),*[round(float(x)*2000) for x in m.group(2,3,4,5)]) for m in re.finditer(r'srcs: net:(.*?)\n\tbbox = \(([-.\d]+), ([-.\d]+)\) - \(([-.\d]+), ([-.\d]+)\) on Layer metal1', (d/'supplemental_drc.txt').read_text())]
fills=[]
for m in re.finditer(r'^\s*- (PHYS_FILL\S+) FILLCELL_X(\d+) (?:\+ SOURCE DIST )?\+ PLACED \( (\d+) (\d+) \) (\w+) ;',s,re.M):
 n,k,x,y,o=m.groups();x=int(x);y=int(y);w=int(k)*380
 fills.append((n,x,y,w,o))
print('filler count',len(fills),'markers',len(marks));assert len(fills)==15837
bad={}
for n,x1,y1,x2,y2 in marks:
 hit=[]
 for f,x,y,w,o in fills:
  for yy in [y,y+2800]:
   if min(x+w,x2)>max(x,x1) and min(yy+170,y2)>max(yy-170,y1):
    hit.append(f);bad[f]=(x,y,w,o)
 print(n,(x1,y1,x2,y2),'hits',hit)
 assert hit
print('remove',len(bad))
(d/'blocked_fillers.json').write_text(json.dumps(bad,indent=2));(d/'blocked_fillers.tcl').write_text('set bad_fillers {'+' '.join(sorted(bad))+'}\n')
