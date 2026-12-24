"""Compare top route polygons and GDS placements to exact previous accepted stream."""
import collections,json,sys
from pathlib import Path
import klayout.db as k
def read(path):
 l=k.Layout();l.read(str(path));t=l.top_cell();assert t.name=='riscv_core';return l,t
a,ta=read(sys.argv[1]);b,tb=read(sys.argv[2]);assert a.dbu==b.dbu
la={(a.get_info(i).layer,a.get_info(i).datatype):i for i in a.layer_indices()}
lb={(b.get_info(i).layer,b.get_info(i).datatype):i for i in b.layer_indices()}
diff=[]
for key in sorted(set(la)|set(lb)):
 ra=k.Region(ta.shapes(la[key])) if key in la else k.Region()
 rb=k.Region(tb.shapes(lb[key])) if key in lb else k.Region()
 if not (ra^rb).is_empty():diff.append(key)
def instances(l,t):
 return collections.Counter((l.cell(i.cell_index).name,str(i.cplx_trans),str(i.a),str(i.b),i.na,i.nb) for i in t.each_inst())
ia,ib=instances(a,ta),instances(b,tb)
removed=ia-ib;added=ib-ia
assert not diff and not added and sum(removed.values())==7
masters=collections.Counter()
for key,v in removed.items():masters[key[0]]+=v
assert masters=={'BUFx8_ASAP7_75t_L':1,'BUFx2_ASAP7_75t_L':6},masters
out={'scope':'same top-level routed-layer polygons, only seven dummy cell placements removed; no full deck or LVS','top_level_shape_xor_layers':diff,'old_instances':sum(ia.values()),'new_instances':sum(ib.values()),'removed_master_counts':dict(masters),'added_instances':sum(added.values()),'removed_placements':[{ 'master':key[0],'transform':key[1],'count':v} for key,v in removed.items()]}
Path('geometry_removal_evidence.json').write_text(json.dumps(out,indent=2)+'\n');print(out)
