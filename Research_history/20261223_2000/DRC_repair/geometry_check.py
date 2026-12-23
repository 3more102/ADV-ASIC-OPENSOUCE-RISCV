from pathlib import Path
import re,json
import klayout.db as db
def read_marker(p):
 out=[]
 t=p.read_text()
 for m in re.finditer(r'violation type: (.*?)\s+srcs: net:(.*?)\s+bbox = \(([-.\d]+), ([-.\d]+)\) - \(([-.\d]+), ([-.\d]+)\) on Layer (\w+)',t):
  out.append((m[1],m[2],list(map(float,m.group(3,4,5,6))),m[7]))
 return out
def load_net(deftext,n):
 return re.search(r'^\s*- '+re.escape(n)+r'\s+.*?;\s*$',deftext,re.M|re.S).group(0)
def mkbox(vals,unit):
 return db.Box(*[round(v*unit) for v in vals])
def tech_vias(t,layer,unit):
 out={}
 for m in re.finditer(r'^VIA (\w+)(?: DEFAULT)?\n(.*?)^END \1',t,re.M|re.S):
  r=re.search(r'LAYER '+layer+r'\s*;\s*RECT ([^;]+)',m[2])
  if r:out[m[1]]=mkbox(list(map(float,r[1].split())),unit)
 return out
s=Path('original.def').read_text();u=int(re.search(r'UNITS DISTANCE MICRONS (\d+)',s)[1]);assert u==2000
t=Path('/workspace/scratch/28f8c030598d/riscv-sequential-gate/physical/platform/lef/NangateOpenCellLibrary.tech.lef').read_text()
m3=re.search(r'^LAYER metal3\s*\n(.*?)^END metal3',t,re.M|re.S)[1]
w=round(float(re.search(r'^\s*WIDTH (\S+) ;',m3,re.M)[1])*u)
vias=tech_vias(t,'metal3',u);r=[]
for typ,n,bbox,l in read_marker(Path('/tmp/nangate_inputfast/supplemental_drc.txt')):
 assert typ=='Metal Spacing' and l=='metal3' and ' net:' not in n
 segs=db.Region();vreg=db.Region();src=[]
 for line in load_net(s,n).splitlines():
  p=re.match(r'^\s*(?:\+ ROUTED|NEW) (metal\d+) \( (\d+) (\d+) \) (?:(\( (\d+|\*) (\d+|\*) \))|(via\d+_\d+))\s*;?\s*$',line)
  if not p:continue
  layer,x,y,_,x2,y2,via=p.groups();x=int(x);y=int(y)
  if via and via in vias:
   a=vias[via].moved(x,y)
   vreg.insert(a)
  elif not via and layer==l:
   x2=x if x2=='*' else int(x2);y2=y if y2=='*' else int(y2)
   # DEF default extension is half the wire width at both ends, exact native segment geometry.
   a=db.Box(min(x,x2)-w//2,min(y,y2)-w//2,max(x,x2)+w//2,max(y,y2)+w//2)
   segs.insert(a)
 marker=db.Region(mkbox(bbox,u));whole=(segs+vreg).merged()
 miss=marker-whole;ms=marker-segs;mv=marker-vreg
 area=marker.area();assert area>0
 r.append({'net':n,'marker_um':bbox,'marker_area_dbu2':area,'uncovered_by_union_dbu2':miss.area(),'uncovered_by_wire_dbu2':ms.area(),'uncovered_by_vias_alone_dbu2':mv.area(),'width_um':w/u,'marker_fully_covered_by_contiguous_wire':ms.is_empty()})
print(json.dumps(r,indent=2))
assert len(r)==5 and all(x['marker_fully_covered_by_contiguous_wire'] and x['uncovered_by_union_dbu2']==0 for x in r)
Path('marker_geometry_evidence.json').write_text(json.dumps({'scope':'Independent KLayout 0.30.14 local Boolean union of native DEF route rectangles and exact LEF via enclosures; not full DRC, not a rule waiver. Every reported same-net gap is covered by continuous metal3 wire.', 'results':r},indent=2))
