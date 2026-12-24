"""Verify pinned native/replayed nominal and artificial stress evidence."""
from pathlib import Path
import hashlib,json,re,subprocess,sys
P=Path(__file__).resolve().parents[1];N=P/'ASIC/asap7_margin_2517_2pct';R=P/'Verification/asap7_margin_2517_2pct_replay';e=json.loads((P/'Verification/20261224_1000_asap7_margin_2517_Evidence.json').read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert e['accepted'] and e['nominal_mhz']==2536 and e['stress_mhz']==2517 and e['stress_fail_mhz']==2518
assert (e['fixed_io_max_ps'],e['fixed_io_min_ps'],e['uncertainty_ps'],e['output_load_ff'])==(200,80,50,10)
for d,key in [(N,'native_sha256'),(R,'replay_sha256')]:
 for f,h in e[key].items():assert sha(d/f)==h,(d,f)
 assert (d/'supplemental_drc.txt').stat().st_size==0
 assert (P/'ASIC/asap7_leaf_rebalance_2532/routed.drc').stat().st_size==0
 for f,a,t in [(2536,'0.020928','0.000000'),(2537,'-0.134504','-0.172154')]:
  s=(d/f'audit_{f}.log').read_text()
  assert re.findall(r'^worst slack ([-.\d]+)',s,re.M)==[a,'3.084671']
  assert re.search(r'^tns ([-.\d]+)',s,re.M).group(1)==t
  assert not s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()
  u=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(u.split())==sorted((d/'routed.unloaded.txt').read_text().split())
 s=(d/'audit_margin.log').read_text()
 for f,a,h,t in [('2517','0.111508','0.573999','0.000000'),('2518','-0.046255','0.573999','-0.046255')]:
  assert f'STRESS_BOUNDARY 2 {f}\nworst slack {a}\nworst slack {h}\ntns {t}\nELECTRICAL_BEGIN\nELECTRICAL_END' in s
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert all('TIED_OUTPUT {mem_addr['+str(i)+']}' in (d/'constants.log').read_text() for i in (0,1))
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
subprocess.run([sys.executable,str(N/'verify_geometry.py'),str(P)],check=True)
assert e['scoped_gds']['overlap_count']==0 and sha(N/'GDS_scope/bundle.gds')==e['scoped_gds']['gds_sha256']
assert e['gds_geometry']['top_level_polygon_xor_empty'] and e['gds_geometry']['added_placements']==e['gds_geometry']['removed_placements']==6
print('PASS 2536 nominal and 2517 artificial ±2% stress, independent route-preserving ECO/RCX replay, mapped/DRC/electrical/GDS scope.')
