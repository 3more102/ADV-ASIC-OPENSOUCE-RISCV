import json,hashlib,re,sys,subprocess
from pathlib import Path
P=Path(__file__).resolve().parents[1]
N=P/'ASIC/asap7_output_resize_2537';R=P/'Verification/asap7_output_resize_2537_replay'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def point(s,label,a,h,t):
 assert label+'\nworst slack '+a+'\nworst slack '+h+'\ntns '+t in s,label
def neg(d):
 s=(d/'hold_all.log').read_text().split('Startpoint')[1]
 v=list(map(float,re.findall(r'^\S[^\n]*?\s(-\d+\.\d+)\s*$',s,re.M)))
 return {'negative_endpoints':len(v),'worst_ps':min(v),'sum_rounded_endpoint_slack_ps':round(sum(v),6)}
for d in (N,R):
 for q in d.glob('*.exit'):assert q.read_text().strip()=='0',q
 assert not (d/'routed.drc').stat().st_size and not (d/'supplemental_drc.txt').stat().st_size
 assert 'Number of violations = 0.' in (d/'route.log').read_text()
 for f,a,t in [(2536,'0.188280','0.000000'),(2537,'0.032849','0.000000'),(2538,'-0.122471','-0.169406')]:
  s=(d/f'audit_{f}.log').read_text();point(s,'',a,'1.120118',t)
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
 s=(d/'audit_SS_boundary.log').read_text()
 point(s,'CORNER_POINT SS 2280','0.001110','11.562848','0.000000')
 point(s,'CORNER_POINT SS 2281','-0.191180','11.562848','-0.191180')
 for f in ('audit_SS_boundary.log','audit_FF.log'):
  s=(d/f).read_text()
  assert not s.split('ELECTRICAL_BEGIN')[1].split('ELECTRICAL_END')[0].strip()
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 point(s,'CORNER_POINT FF 2280','66.729843','-11.503104','0.000000')
 s=(d/'audit_margin.log').read_text()
 point(s,'STRESS_BOUNDARY 2 2517','0.282205','-1.277631','0.000000')
 point(s,'STRESS_BOUNDARY 2 2518','0.124442','-1.277631','0.000000')
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert all('TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text() for i in (0,1))
 assert neg(d)=={'negative_endpoints':270,'worst_ps':-11.503104,'sum_rounded_endpoint_slack_ps':-976.641241}
 for c in ('SS','FF'):assert 'BIND_TOTAL 8793 TYPES 145 MISMATCH 0 BAD 0' in (d/f'bind_{c}.log').read_text()
 assert 'PASS 99 Liberty logic and LEF equivalent except threshold implant' in (d/'model_contract.log').read_text()
assert sha(N/'fresh.def')==sha(P/'ASIC/asap7_corner_2276/routed.def')
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
contract=json.loads((N/'physical_contract.json').read_text())
assert contract['instances']==8793 and contract['exact_unchanged_pin_connectivity'] and contract['pin_section_exact'] and contract['changed_placed_instances']==9 and len(contract['changed_masters'])==7
gds=json.loads((N/'GDS_scope/vt_overlap_evidence.json').read_text())
assert gds['overlap_count']==0 and sha(N/'GDS_scope/bundle.gds')==gds['gds_sha256']
assert 'PASS 99 cell signal GDS geometries' in (N/'GDS_scope/cell_geometry.log').read_text()
rg=json.loads((R/'GDS_scope/replay_geometry.json').read_text())
assert rg['all_recursive_layer_xor_empty'] and rg['native_sha256']==sha(N/'GDS_scope/bundle.gds') and rg['replay_sha256']==sha(R/'GDS_scope/bundle.gds')
rg_vt=json.loads((R/'GDS_scope/vt_overlap_evidence.json').read_text());assert rg_vt['overlap_count']==0 and rg_vt['gds_sha256']==rg['replay_sha256']
names=['routed.odb','routed.def','routed.v','routed.spef','routed.drc','audit_2536.log','audit_2537.log','audit_2538.log','audit_SS_boundary.log','audit_FF.log','audit_margin.log','hold_all.log','mapped.log','direct.log','constants.log','routed.unloaded.txt','supplemental_drc.txt']
e={'scope':'Fresh detailed route of seven-clock-leaf physical resize, clean DEF import, independent deterministic reroute; 9 placement/master records; not full foundry or manufactured silicon; FF and stress hold remain open.','nominal_mhz':2537,'nominal_setup_ps':0.032849,'nominal_hold_ps':1.120118,'nominal_fail_mhz':2538,'nominal_fail_setup_ps':-0.122471,'ss_mhz':2280,'ss_setup_ps':0.001110,'ss_hold_ps':11.562848,'ss_fail_mhz':2281,'ss_fail_setup_ps':-0.191180,'ff_at_2280_setup_ps':66.729843,'ff_hold_ps':-11.503104,'ff_hold_summary':neg(N),'ff_hold_closed':False,'stress_2518_hold_ps':-1.277631,'stress_2518_setup_ps':0.124442,'stress_hold_closed':False,'physical_contract':contract,'gds':gds,'gds_replay':rg,'gds_replay_vt':rg_vt,'native_sha256':{n:sha(N/n) for n in names},'replay_sha256':{n:sha(R/n) for n in names},'mapped_retired':1563,'register_values':50016,'cycles':17628,'bound_types':145,'contract_types':99,'native_DRT':0,'supplemental_DRC':0}
out=P/'Verification/20261224_1300_asap7_output_resize2537_Evidence.json'
assert json.loads(out.read_text())==e
subprocess.run([sys.executable,str(N/'verify_physical_contract.py'),str(P)],check=True)
print('PASS independent fresh DRT/RCX and mapped; nominal 2537/2538 and SS 2280/2281; FF/stress hold remain open.')
