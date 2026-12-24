from pathlib import Path
from collections import Counter
import hashlib,json,sys,klayout.db as k
a=Path(sys.argv[1]);b=Path('bundle.gds');L=[];T=[]
for p in (a,b):
 l=k.Layout();l.read(str(p));t=l.top_cell();assert t.name=='riscv_core';L.append(l);T.append(t)
assert L[0].dbu==L[1].dbu
def elems(l,t):
 return Counter((l.cell(i.cell_index).name,str(i.trans),i.na,i.nb,str(i.a),str(i.b)) for i in t.each_inst())
x,y=elems(L[0],T[0]),elems(L[1],T[1])
r=x-y;s=y-x
assert sum(r.values())==sum(s.values())==2
for z,count in r.items():
 other=list(s)
 assert sum(s[o] for o in other if z[0].rsplit('_',1)[0]==o[0].rsplit('_',1)[0] and z[1:]==o[1:])==count
 assert z[0].endswith(('_R','_L','_SL'))
layers={(i.layer,i.datatype) for l in L for i in l.layer_infos()}
for ln,dt in layers:
 def region(l,t):
  i=l.find_layer(ln,dt);return k.Region(t.shapes(i)).merged() if i is not None else k.Region()
 assert (region(L[0],T[0])^region(L[1],T[1])).is_empty(),(ln,dt)
# Also compare recursive polygons on every signal layer; only threshold implants may differ.
recursive_diffs=[]
for ln,dt in sorted(layers):
 def reg(l,t):
  i=l.find_layer(ln,dt);return k.Region(t.begin_shapes_rec(i)).merged() if i is not None else k.Region()
 delta=reg(L[0],T[0])^reg(L[1],T[1])
 if not delta.is_empty():
  assert ln in (97,98),(ln,dt)
  recursive_diffs.append({'layer':ln,'datatype':dt,'xor_area_dbu2':delta.area()})
d={'recursive_nonimplant_xor_empty':True,'recursive_implant_differences':recursive_diffs,'top_level_polygon_xor_empty':True,'removed_placements':sum(r.values()),'added_placements':sum(s.values()),'only_same_base_cell_transform_vt_swaps':True,'base_gds_sha256':hashlib.sha256(a.read_bytes()).hexdigest(),'new_gds_sha256':hashlib.sha256(b.read_bytes()).hexdigest()}
Path('base_geometry_evidence.json').write_text(json.dumps(d,indent=2)+'\n');print(d)
