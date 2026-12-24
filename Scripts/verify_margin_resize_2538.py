"""Validate a fresh two-leaf resize candidate, including exact second native route."""
import json,hashlib,re,sys,subprocess
from pathlib import Path
N,R=map(Path,sys.argv[1:3]);out=Path(sys.argv[3])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def metrics(d):
 x=json.loads((N/'native_candidate_metrics.json').read_text())
 t={}
 for f in (2537,2538,2539):
  s=(d/f'audit_{f}.log').read_text()
  vals=re.findall(r'^worst slack (-?[\d.]+)$',s,re.M);tns=re.findall(r'^tns (-?[\d.]+)$',s,re.M)
  t[str(f)]=list(map(float,vals[-2:]))+[float(tns[-1])]
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 def points(f,label):
  s=(d/f).read_text()
  rows={k:[float(a),float(b),float(c)] for k,a,b,c in re.findall(label+r'[^\n]* (\d+)\nworst slack (-?[\d.]+)\nworst slack (-?[\d.]+)\ntns (-?[\d.]+)',s)}
  chunks=s.split('ELECTRICAL_BEGIN')[1:]
  assert chunks and all(not q.split('ELECTRICAL_END')[0].strip() for q in chunks)
  return rows
 actual={'TT':t,'SS':points('audit_SS_boundary.log','CORNER_POINT'),'stress':points('audit_margin.log','STRESS_BOUNDARY'),'FF':points('audit_FF.log','CORNER_POINT'),'DRT_bytes':(d/'routed.drc').stat().st_size}
 assert actual==x,(d,actual,x)
 ext=points('audit_margin_extended.log','STRESS_BOUNDARY')
 assert ext['2520']==actual['stress']['2520'] and ext['2521'][0]<0
 actual['stress_extended']=ext
 return actual
def neg(d):
 s=(d/'hold_all.log').read_text().split('Startpoint')[1]
 v=list(map(float,re.findall(r'^\S[^\n]*?\s(-\d+\.\d+)\s*$',s,re.M)))
 return {'negative_endpoints':len(v),'worst_ps':min(v) if v else 0.0,'sum_rounded_endpoint_slack_ps':round(sum(v),6)}
def passed(x):return x[0]>=0 and x[1]>=0 and x[2]>=-1e-9
for d in (N,R):
 for f in d.glob('*.exit'):assert f.read_text().strip()=='0',f
 assert not (d/'routed.drc').stat().st_size and not (d/'supplemental_drc.txt').stat().st_size
 assert 'Number of violations = 0.' in (d/'route.log').read_text()
 for f in ('audit_SS_boundary.log','audit_FF.log'):
  s=(d/f).read_text()
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert all('TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text() for i in (0,1))
 for c in ('SS','FF'):assert re.search(r'BIND_TOTAL 8793 TYPES \d+ MISMATCH 0 BAD 0',(d/f'bind_{c}.log').read_text())
 assert re.search(r'PASS \d+ Liberty logic and LEF equivalent except threshold implant',(d/'model_contract.log').read_text())
 assert re.search(r'PASS \d+ cell signal GDS geometries',(d/'GDS_scope/cell_geometry.log').read_text())
 g=json.loads((d/'GDS_scope/vt_overlap_evidence.json').read_text());assert g['overlap_count']==0 and sha(d/'GDS_scope/bundle.gds')==g['gds_sha256']
 metrics(d)
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
assert neg(N)==neg(R)
contract=json.loads((N/'physical_contract.json').read_text())
assert contract==json.loads((R/'physical_contract.json').read_text())
assert contract['instances']==8793 and contract['exact_unchanged_pin_connectivity'] and contract['pin_section_exact'] and len(contract['changed_masters'])==2
gds=json.loads((N/'GDS_scope/vt_overlap_evidence.json').read_text());rg=json.loads((R/'GDS_scope/geometry_evidence.json').read_text());rv=json.loads((R/'GDS_scope/vt_overlap_evidence.json').read_text())
assert rg['all_recursive_layer_xor_empty'] and rg['native_sha256']==sha(N/'GDS_scope/bundle.gds') and rg['replay_sha256']==sha(R/'GDS_scope/bundle.gds')==rv['gds_sha256']
x=metrics(N);tt=max(int(f) for f,v in x['TT'].items() if passed(v));ss=max(int(f) for f,v in x['SS'].items() if passed(v))
st=[int(f) for f,v in x['stress'].items() if passed(v)]
assert tt>=2537 and ss>=2280 and (tt>2537 or ss>2280 or (st and max(st)>=2518))
names=['routed.odb','routed.def','routed.v','routed.spef','routed.drc','audit_2537.log','audit_2538.log','audit_2539.log','audit_SS_boundary.log','audit_FF.log','audit_margin.log','audit_margin_extended.log','hold_all.log','mapped.log','direct.log','constants.log','routed.unloaded.txt','supplemental_drc.txt']
e={'scope':'Fresh detailed route from exact accepted DEF with two same-function clock-leaf drive changes; independent native reroute, nominal RC and predictive PVT models; no foundry signoff or fabricated silicon.','native_DRT':0,'supplemental_DRC':0,'nominal_mhz':tt,'ss_mhz':ss,'artificial_stress_mhz':max(st) if st else None,'timing_points':x,'ff_hold':neg(N),'ff_hold_closed':neg(N)['negative_endpoints']==0,'physical_contract':contract,'gds':gds,'replay_gds':rg,'replay_vt':rv,'native_sha256':{f:sha(N/f) for f in names},'replay_sha256':{f:sha(R/f) for f in names},'mapped_retired':1563,'register_values':50016,'cycles':17628}
if out.is_file():assert json.loads(out.read_text())==e
else:out.write_text(json.dumps(e,indent=2)+'\n')
print('PASS actual independent route plus physical/mapped scoped evidence',tt,ss,st,neg(N))
