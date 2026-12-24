"""Verify exact pinned SS/FF, route-preserving ECO and independent native evidence."""
from pathlib import Path
import hashlib,json,re,subprocess,sys
P=Path(__file__).resolve().parents[1]; N=P/'ASIC/asap7_corner_2084'; R=P/'Verification/asap7_corner_2084_replay'
C=P/'Research_history/20261224_1030/corner_models'
E=json.loads((P/'Verification/20261224_1030_asap7_corner2084_Evidence.json').read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert E['ss_mhz']==2084 and E['nominal_mhz']==2536 and not E['ff_hold_closed']
assert sha(C/'model_sources_verified.json')==E['source_model_manifest_sha256']
assert sha(C/'resolved_links.json')==E['resolved_links_sha256']
def point(s,label,a,h,t):
 assert label+'\nworst slack '+a+'\nworst slack '+h+'\ntns '+t in s,label
def negative(s):
 return [float(x) for x in re.findall(r'^\S.+?\s(-\d+\.\d+)\s*$',s,re.M) if float(x)<0]
for d,k in [(N,'native_sha256'),(R,'replay_sha256')]:
 for f,h in E[k].items():assert sha(d/f)==h,(d,f)
 assert not (d/'supplemental_drc.txt').stat().st_size
 for f,a,t in [(2536,'0.020928','0.000000'),(2537,'-0.134504','-0.153905')]:
  s=(d/f'audit_{f}.log').read_text()
  point(s,'',a,'3.070613',t)
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
 s=(d/'audit_margin.log').read_text()
 point(s,'STRESS_BOUNDARY 2 2517','0.111508','0.675765','0.000000')
 point(s,'STRESS_BOUNDARY 2 2518','-0.046255','0.675765','-0.046255')
 for c in ('SS','FF'):
  s=(d/f'audit_{c}.log').read_text()
  assert not s.split('ELECTRICAL_BEGIN')[1].split('ELECTRICAL_END')[0].strip()
  if c=='SS':
   point(s,'CORNER_POINT SS 2084','0.213329','10.675988','0.000000')
   point(s,'CORNER_POINT SS 2085','-0.016820','10.675988','-0.016820')
  else:point(s,'CORNER_POINT FF 2084','107.959572','-11.729742','0.000000')
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 rows=negative((d/'hold_all.log').read_text().split('Startpoint')[1])
 assert len(rows)==274 and min(rows)==-11.729742 and abs(sum(rows)+919.851712)<1e-6
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 for i in (0,1):assert 'TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text()
for c in ('SS','FF'):assert 'BIND_TOTAL 8793 TYPES 143 MISMATCH 0 BAD 0' in (N/f'bind_{c}.log').read_text()
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
subprocess.run([sys.executable,str(N/'verify_geometry.py'),str(P)],check=True)
assert E['gds_geometry']['top_level_polygon_xor_empty'] and E['gds_geometry']['added_placements']==E['gds_geometry']['removed_placements']==53
assert sha(N/'GDS_scope/bundle.gds')==E['scoped_gds']['gds_sha256'] and E['scoped_gds']['overlap_count']==0
print('PASS exact nominal, stress, actual SS, FF hold failure, fixed route geometry and mapped/replay evidence.')
