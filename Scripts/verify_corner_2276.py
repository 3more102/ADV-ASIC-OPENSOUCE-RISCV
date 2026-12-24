import json,hashlib,re,sys
from pathlib import Path
P=Path(__file__).resolve().parents[1];N=P/'ASIC/asap7_corner_2276';R=P/'Verification/asap7_corner_2276_replay';prior=P/'ASIC/asap7_corner_2243';C=P/'Research_history/20261224_1030/corner_models'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def point(s,label,a,h,t):assert label+'\nworst slack '+a+'\nworst slack '+h+'\ntns '+t in s,label
def neg(d):
 rows=re.findall(r'^\S[^\n]*?\s(-\d+\.\d+)\s*$',(d/'hold_all.log').read_text().split('Startpoint')[1],re.M)
 v=list(map(float,rows));return {'negative_endpoints':len(v),'worst_ps':min(v),'sum_rounded_endpoint_slack_ps':round(sum(v),6)}
names=['routed.odb','routed.def','routed.v','routed.spef','audit_2536.log','audit_2537.log','audit_SS.log','audit_FF.log','audit_margin.log','hold_all.log','mapped.log','direct.log','constants.log','routed.unloaded.txt','supplemental_drc.txt']
for d in [N,R]:
 for q in d.glob('*.exit'):assert q.read_text().strip()=='0',q
 assert not (d/'supplemental_drc.txt').stat().st_size
 for f,a,t in [(2536,'0.004066','0.000000'),(2537,'-0.151365','-0.199521')]:
  s=(d/f'audit_{f}.log').read_text();point(s,'',a,'3.071529',t)
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
 for c in ('SS','FF'):
  s=(d/f'audit_{c}.log').read_text()
  assert not s.split('ELECTRICAL_BEGIN')[1].split('ELECTRICAL_END')[0].strip()
  if c=='SS':
   point(s,'CORNER_POINT SS 2276','0.045519','10.657531','0.000000')
   point(s,'CORNER_POINT SS 2277','-0.147438','10.657531','-0.147438')
  else:point(s,'CORNER_POINT FF 2276','67.454155','-10.342699','0.000000')
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 s=(d/'audit_margin.log').read_text()
 point(s,'STRESS_BOUNDARY 2 2517','0.094300','0.676556','0.000000')
 point(s,'STRESS_BOUNDARY 2 2518','-0.063463','0.676556','-0.063463')
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert all('TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text() for i in (0,1))
 assert neg(d)=={'negative_endpoints':268,'worst_ps':-10.342699,'sum_rounded_endpoint_slack_ps':-946.957636},neg(d)
for c in ('SS','FF'):
 assert 'BIND_TOTAL 8793 TYPES 144 MISMATCH 0 BAD 0' in (N/f'bind_{c}.log').read_text()
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
assert (P/'ASIC/asap7_leaf_rebalance_2532/routed.drc').stat().st_size==0
geom=json.loads((N/'GDS_scope/geometry_evidence.json').read_text());gds=json.loads((N/'GDS_scope/vt_overlap_evidence.json').read_text())
assert geom['added_placements']==geom['removed_placements']==34 and geom['top_level_polygon_xor_empty']
assert sha(N/'GDS_scope/bundle.gds')==gds['gds_sha256'] and gds['overlap_count']==0
e={'scope':'Route-preserving 34 further exact same-family VT changes from 2243 companion; real official SS/FF models, fixed nominal RC, inherited DRT0, no full MCMM or manufactured silicon; FF hold still open.','nominal_mhz':2536,'nominal_setup_ps':0.004066,'nominal_hold_ps':3.071529,'artificial_stress_mhz':2517,'artificial_stress_setup_ps':0.094300,'artificial_stress_hold_ps':0.676556,'ss_mhz':2276,'ss_setup_ps':0.045519,'ss_hold_ps':10.657531,'ss_fail_mhz':2277,'ss_fail_setup_ps':-0.147438,'prior_ss_mhz':2243,'ff_at_2276_setup_ps':67.454155,'ff_hold_ps':-10.342699,'ff_negative_endpoints':268,'prior_ff_negative_endpoints':268,'ff_hold_closed':False,'ff_hold_summary':neg(N),'prior_ff_hold_summary':neg(prior),'official_model_commit':'6db8d4d4e61e09480e439870b1e083476d0304ad','source_model_manifest_sha256':sha(C/'model_sources_verified.json'),'resolved_links_sha256':sha(C/'resolved_links.json'),'native_sha256':{n:sha(N/n) for n in names},'replay_sha256':{n:sha(R/n) for n in names},'scoped_gds':gds,'gds_geometry':geom,'actual_mapping_8793_instances':True,'bound_types':144,'logic_lef_gds_contract_types':98,'retired':1563,'register_values':50016,'cycles':17628}
out=P/'Verification/20261224_1230_asap7_corner2276_Evidence.json';assert json.loads(out.read_text())==e;print('PASS exact replay, real SS 2276/2277, FF hold still open, nominal/stress, geometry and mapped',neg(N))

import subprocess
subprocess.run([sys.executable,str(N/'verify_geometry.py'),str(P)],check=True)
