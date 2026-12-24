import klayout.db as k,sys,json,hashlib
from collections import Counter
from pathlib import Path
a,b=map(Path,sys.argv[1:3]); ls=[];tops=[]
for p in (a,b):
 l=k.Layout();l.read(str(p));t=l.top_cell();assert t.name=='riscv_core';ls.append(l);tops.append(t)
assert ls[0].dbu==ls[1].dbu
def instances(l,t):return Counter((l.cell(i.cell_index).name,str(i.trans),i.na,i.nb,str(i.a),str(i.b)) for i in t.each_inst())
assert instances(ls[0],tops[0])==instances(ls[1],tops[1])
keys={(i.layer,i.datatype) for l in ls for i in l.layer_infos()}
for n,d in keys:
 def reg(l,t):
  i=l.find_layer(n,d);return k.Region(t.begin_shapes_rec(i)).merged() if i is not None else k.Region()
 assert (reg(ls[0],tops[0])^reg(ls[1],tops[1])).is_empty(),(n,d)
r={'scope':'Independent DEF-to-GDS stream comparison; exact hierarchy transforms and recursive polygon XOR on every present layer, not full foundry DRC/LVS','dbu_um':ls[0].dbu,'layer_count':len(keys),'top_instances':sum(instances(ls[0],tops[0]).values()),'all_recursive_layer_xor_empty':True,'native_sha256':hashlib.sha256(a.read_bytes()).hexdigest(),'replay_sha256':hashlib.sha256(b.read_bytes()).hexdigest()}
print(json.dumps(r,indent=2))
