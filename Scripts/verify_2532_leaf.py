"""Verify complete archived 2532 MHz native and leaf-resize replay evidence."""
from pathlib import Path
import hashlib,json,re
P=Path(__file__).resolve().parents[1]
N=P/'ASIC/asap7_leaf_rebalance_2532';R=P/'Verification/asap7_leaf_rebalance_2532_replay';E=P/'Verification/20261224_0600_asap7_leaf_rebalance_2532_Evidence.json'
e=json.loads(E.read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert e['accepted'] and e['peak_mhz']==2532
for d,k in [(N,'native_sha256'),(R,'replay_sha256')]:
    for f,h in e[k].items():assert sha(d/f)==h,(d,f)
    for f in ['routed.drc','supplemental_drc.txt']:assert (d/f).stat().st_size==0,(d,f)
    for f,x,t in [(2532,'0.118239','0.000000'),(2533,'-0.037692','-0.037692')]:
        s=(d/f'audit_{f}.log').read_text()
        assert re.findall(r'^worst slack ([-.\d]+)',s,re.M)==[x,'0.202088']
        assert re.search(r'^tns ([-.\d]+)',s,re.M).group(1)==t
        assert s.split('ELECTRICAL_VIOLATORS_BEGIN')[1].split('ELECTRICAL_VIOLATORS_END')[0].strip()==''
        unloaded=s.split('Found 97 unannotated drivers.\n')[1].split('Found 0 partially unannotated drivers.')[0]
        assert sorted(unloaded.split())==sorted((d/'routed.unloaded.txt').read_text().split())
        assert 'mem_addr[0]' in s and 'mem_addr[1]' in s
    assert 'retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
    const=(d/'constants.log').read_text()
    assert 'TIED_OUTPUT {mem_addr[0]} {{riscv_core_1 TIELOx1_ASAP7_75t_R L}}' in const
    assert 'TIED_OUTPUT {mem_addr[1]} {{riscv_core_2 TIELOx1_ASAP7_75t_R L}}' in const
for f in ('routed.odb','routed.def','routed.v'):assert sha(N/f)==sha(R/f)
norm=lambda p:re.sub(rb'^\*DATE .*$',b'',p.read_bytes(),flags=re.M)
assert norm(N/'routed.spef')==norm(R/'routed.spef')
assert e['scoped_gds']['overlap_count']==0
assert sha(N/'GDS_scope/bundle.gds')==e['scoped_gds']['gds_sha256']
print('PASS 2532 MHz native and independent leaf-rebalance route, exact hashes, DRC, electrical, coverage, mapped outcomes, scoped GDS.')
