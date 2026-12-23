import klayout.db as k,json,hashlib
from pathlib import Path
R=Path('/tmp/RISCV_DATA_PACKAGE')
files={'R':R/'Research_history/20261223_2000/pending/asap7sc7p5t_28_R_220121a.gds','L':R/'ASIC/asap7_route_preserving_2195/GDS_scope/asap7sc7p5t_28_L_220121a.gds','SL':R/'Research_history/20261223_2000/pending/asap7sc7p5t_28_SL_220121a.gds'}
layouts={}
for v,p in files.items():
 l=k.Layout();l.read(str(p));layouts[v]=l
assert len({l.dbu for l in layouts.values()})==1
def reg(l,c,layer,datatype):
 idx=l.find_layer(layer,datatype);return k.Region(c.begin_shapes_rec(idx)).merged() if idx is not None else k.Region()
proof=[]
for e in json.loads(Path('../vt_contract.json').read_text()):
 v=e['vt'];a=layouts['R'];b=layouts[v];c=a.cell(e['rvt']);d=b.cell(e['low']);assert c is not None and d is not None
 keys={(i.layer,i.datatype) for x in (a,b) for i in x.layer_infos()};diff=[]
 for n,t in sorted(keys):
  x=reg(a,c,n,t)^reg(b,d,n,t)
  if not x.is_empty():diff.append({'layer':n,'datatype':t,'xor_area_dbu2':x.area()})
 assert {z['layer'] for z in diff}==({98} if v=='L' else {97}),(e,diff)
 proof.append({'rvt':e['rvt'],'low':e['low'],'vt':v,'differences':diff})
Path('library_cell_gds_geometry.json').write_text(json.dumps({'dbu_um':layouts['R'].dbu,'cells':proof,'source_sha256':{v:hashlib.sha256(p.read_bytes()).hexdigest()for v,p in files.items()}},indent=2));print('PASS',len(proof),'cell signal GDS geometries; threshold implants only')
