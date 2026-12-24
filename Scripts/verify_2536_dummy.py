"""Verify accepted exact route-preserving CTS load removal and independent replay."""
from pathlib import Path
import hashlib,json,re
P=Path(__file__).resolve().parents[1]
B=P/'ASIC/asap7_hold_margin_2532';N=P/'ASIC/asap7_dummy_load_2536';R=P/'Verification/asap7_dummy_load_2536_replay'
E=P/'Verification/20261224_0830_asap7_dummy_load_2536_Evidence.json';e=json.loads(E.read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert e['accepted'] and e['peak_mhz']==2536
names=e['removed_dummy_instances'];assert names==['clkload2','clkload75','clkload80','clkload81','clkload83','clkload85','clkload87']
a=(B/'routed.def').read_text();b=(N/'routed.def').read_text()
for n in names:
 a,c=re.subn(r'^\s*- '+n+r' [^;]+;\n','',a,flags=re.M);assert c==1
 a,d=re.subn(r' \( '+n+r' A \)','',a);assert d==1
a=re.sub(r'COMPONENTS (\d+) ;',lambda m:'COMPONENTS '+str(int(m[1])-7)+' ;',a,count=1)
assert a.split()==b.split()
a=(B/'routed.v').read_text();b=(N/'routed.v').read_text()
for n in names:
 a,c=re.subn(r'^\s*\w+ '+n+r' \(\.A\([^)]+\)\);\n','',a,flags=re.M);assert c==1
assert a.split()==b.split()
for d,k in [(N,'native_sha256'),(R,'replay_sha256')]:
 for f,h in e[k].items():assert sha(d/f)==h,(d,f)
 assert (d/'supplemental_drc.txt').stat().st_size==0 and (P/'ASIC/asap7_leaf_rebalance_2532/routed.drc').stat().st_size==0
 for f,x,t in [(2536,'0.020928','0.000000'),(2537,'-0.134504','-0.293862')]:
  s=(d/f'audit_{f}.log').read_text()
  assert re.findall(r'^worst slack ([-.\d]+)',s,re.M)==[x,'3.084671']
  assert re.search(r'^tns ([-.\d]+)',s,re.M).group(1)==t
  assert s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()==''
  unloaded=s.split('Found 90 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
  assert sorted(unloaded.split())==sorted((d/'routed.unloaded.txt').read_text().split())
  assert 'mem_addr[0]' in s and 'mem_addr[1]' in s
 assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 const=(d/'constants.log').read_text()
 assert 'TIED_OUTPUT {mem_addr[0]} {{riscv_core_1 TIELOx1_ASAP7_75t_R L}}' in const
 assert 'TIED_OUTPUT {mem_addr[1]} {{riscv_core_2 TIELOx1_ASAP7_75t_R L}}' in const
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$' ,b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
g=json.loads((N/'GDS_scope/geometry_removal_evidence.json').read_text())
assert g['top_level_shape_xor_layers']==[] and g['added_instances']==0 and g['old_instances']-g['new_instances']==7
assert g['removed_master_counts']=={'BUFx2_ASAP7_75t_L':6,'BUFx8_ASAP7_75t_L':1}
assert e['scoped_gds']['overlap_count']==0
assert sha(N/'GDS_scope/bundle.gds')==e['scoped_gds']['gds_sha256']
print('PASS 2536 MHz independent same-route dummy removal, exact DEF/V geometry, timing, DRC, annotations, constants, mapped and scoped GDS.')
