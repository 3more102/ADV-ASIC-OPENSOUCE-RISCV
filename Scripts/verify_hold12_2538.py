"""Exact fresh targeted hold companion validation; separate from peak stress route."""
import json,hashlib,re,sys
from pathlib import Path
N,R=map(Path,sys.argv[1:3]);out=Path(sys.argv[3])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def neg(d):
 s=(d/'hold_all.log').read_text().split('Startpoint')[1];v=list(map(float,re.findall(r'^\S[^\n]*?\s(-\d+\.\d+)\s*$',s,re.M)))
 return {'negative_endpoints':len(v),'worst_ps':min(v) if v else 0.,'sum_rounded_endpoint_slack_ps':round(sum(v),6)}
def metrics(d):
 x=json.loads((N/'candidate_metrics.json').read_text());t={}
 for f in (2537,2538,2539):
  s=(d/f'audit_{f}.log').read_text();vals=re.findall(r'^worst slack (-?[\d.]+)$',s,re.M);tns=re.findall(r'^tns (-?[\d.]+)$',s,re.M);t[str(f)]=list(map(float,vals[-2:]))+[float(tns[-1])]
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 def points(f,label):
  s=(d/f).read_text();rows={k:[float(a),float(b),float(c)] for k,a,b,c in re.findall(label+r'[^\n]* (\d+)\nworst slack (-?[\d.]+)\nworst slack (-?[\d.]+)\ntns (-?[\d.]+)',s)}
  chunks=s.split('ELECTRICAL_BEGIN')[1:];assert chunks and all(not q.split('ELECTRICAL_END')[0].strip() for q in chunks);return rows
 actual={'TT':t,'SS':points('audit_SS_boundary.log','CORNER_POINT'),'FF':points('audit_FF.log','CORNER_POINT'),'stress':points('audit_margin_extended.log','STRESS_BOUNDARY'),'hold':neg(d),'DRT_bytes':(d/'routed.drc').stat().st_size}
 assert actual==x,(d,actual,x);ext=points('audit_margin_boundary.log','STRESS_BOUNDARY')
 assert ext['2520']==actual['stress']['2520'] and ext['2520'][0]<0 and min(ext['2519'][:2])>=0;actual['stress_boundary']=ext
 return actual
for d in (N,R):
 for f in d.glob('*.exit'):assert f.read_text().strip()=='0',f
 assert not (d/'routed.drc').stat().st_size and not (d/'supplemental_drc.txt').stat().st_size
 assert 'Number of violations = 0.' in (d/'route.log').read_text()
 for f in ('audit_SS_boundary.log','audit_FF.log'):
  s=(d/f).read_text();u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert all('TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text() for i in (0,1))
 for c in ('SS','FF'):assert 'BIND_TOTAL 8805 TYPES 145 MISMATCH 0 BAD 0' in (d/f'bind_{c}.log').read_text()
 assert 'PASS 99 Liberty logic and LEF equivalent' in (d/'model_contract.log').read_text()
 assert 'PASS 99 cell signal GDS geometries' in (d/'GDS_scope/cell_geometry.log').read_text()
 vg=json.loads((d/'GDS_scope/vt_overlap_evidence.json').read_text());assert vg['overlap_count']==0 and vg['gds_sha256']==sha(d/'GDS_scope/bundle.gds')
 metrics(d)
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
assert neg(N)==neg(R)=={'negative_endpoints':253,'worst_ps':-9.026627,'sum_rounded_endpoint_slack_ps':-851.875703}
c=json.loads((N/'structure_contract.json').read_text());assert c==json.loads((R/'structure_contract.json').read_text()) and c['base_instances']==8793 and c['new_instances']==8805 and c['pin_section_exact'] and c['exact_collapsed_connectivity'] and len(c['inserted'])==12
gds=json.loads((N/'GDS_scope/vt_overlap_evidence.json').read_text());rg=json.loads((R/'GDS_scope/geometry_evidence.json').read_text());rv=json.loads((R/'GDS_scope/vt_overlap_evidence.json').read_text())
assert rg['all_recursive_layer_xor_empty'] and rg['native_sha256']==sha(N/'GDS_scope/bundle.gds') and rg['replay_sha256']==sha(R/'GDS_scope/bundle.gds')==rv['gds_sha256']
x=metrics(N)
def ok(v):return min(v[:2])>=0 and v[2]>=-1e-9
assert ok(x['TT']['2538']) and not ok(x['TT']['2539']) and ok(x['SS']['2281']) and not ok(x['SS']['2282'])
assert x['hold']['negative_endpoints']<265 and x['hold']['worst_ps']>-10.769205 and x['hold']['sum_rounded_endpoint_slack_ps']>-968.608604
names=['routed.odb','routed.def','routed.v','routed.spef','routed.drc','audit_2537.log','audit_2538.log','audit_2539.log','audit_SS_boundary.log','audit_FF.log','audit_margin_extended.log','audit_margin_boundary.log','hold_all.log','mapped.log','direct.log','constants.log','routed.unloaded.txt','supplemental_drc.txt']
e={'scope':'Fresh targeted 12-data-buffer hold companion retaining TT/SS peak; separate prior route has higher artificial stress boundary. Exact independent native replay. Not full MCMM/LVS/PDN or fabricated silicon; FF hold remains open.','native_DRT':0,'supplemental_DRC':0,'nominal_mhz':2538,'ss_mhz':2281,'artificial_stress_mhz':2519,'timing_points':x,'ff_hold':neg(N),'ff_hold_closed':False,'structure_contract':c,'gds':gds,'replay_gds':rg,'replay_vt':rv,'native_sha256':{f:sha(N/f) for f in names},'replay_sha256':{f:sha(R/f) for f in names},'mapped_retired':1563,'register_values':50016,'cycles':17628}
if out.exists():assert json.loads(out.read_text())==e
else:out.write_text(json.dumps(e,indent=2)+'\n')
print('PASS actual independent fresh hold12 route, physical/mapped scope, same TT2538/SS2281; separate stress2519',neg(N))
