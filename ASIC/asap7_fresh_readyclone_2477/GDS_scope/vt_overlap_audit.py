import klayout.db as k,json,hashlib
from pathlib import Path
p=Path('bundle.gds');l=k.Layout();l.read(str(p));top=l.top_cell();assert top.name=='riscv_core'
# Exactly the pinned ASAP7 DRC deck VT.AUX.2 formula (not full deck).
def reg(n):
 i=l.find_layer(n,0);return k.Region(top.begin_shapes_rec(i)).merged() if i is not None else k.Region()
a,b,c=reg(98),reg(97),reg(110);over=(a&b)+(a&c)+(b&c);r={'scope':'Only official VT.AUX.2 overlap rule on final exact GDS; full deck not completed','source_rule':'((lvt & slvt) + (lvt & sramvt) + (slvt & sramvt))','gds_sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'lvt_area_um2':a.area()*l.dbu**2,'slvt_area_um2':b.area()*l.dbu**2,'sramvt_area_um2':c.area()*l.dbu**2,'overlap_count':over.count(),'overlap_area_um2':over.area()*l.dbu**2}
Path('vt_overlap_evidence.json').write_text(json.dumps(r,indent=2));print(r);assert over.is_empty()
