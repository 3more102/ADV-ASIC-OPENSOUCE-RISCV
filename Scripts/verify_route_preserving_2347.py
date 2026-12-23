#!/usr/bin/env python3
"""Static integrity checks for 2347 MHz route-preserving clock/data VT optimization."""
from pathlib import Path
import hashlib,json,re
P=Path(__file__).resolve().parents[1];D=P/'ASIC/asap7_route_preserving_2347';R=P/'Verification/asap7_route_preserving_2347_replay';B=P/'ASIC/asap7_mixed_2116';O=P/'ASIC/asap7_route_preserving_2195';e=json.loads((P/'Verification/20261223_2230_asap7_route_preserving_2347_Evidence.json').read_text())
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
for folder,key in ((D,'native_hashes'),(R,'replay_hashes')):
 for n,h in e[key].items():assert sha(folder/n)==h,n
for ext in ('odb','v','def'):assert sha(D/f'target.{ext}')==sha(R/f'target.{ext}'),ext
norm_spef=lambda p:re.sub(rb'^\*DATE[^\n]*\n',b'',p.read_bytes(),flags=re.M)
assert norm_spef(D/'target.spef')==norm_spef(R/'target.spef')
assert (B/'routed.drc').stat().st_size==0
norm=lambda s:re.sub(r'(_ASAP7_75t)_(?:R|L|SL)\b',r'\1_VT',s)
sec=lambda s,n:re.search(r'^'+n+r'\b.*?^END '+n+r'\b',s,re.M|re.S).group()
a=(O/'previous.def').read_text();b=(D/'target.def').read_text()
for n in ('PINS','NETS'):assert sec(a,n)==sec(b,n)
assert norm(sec(a,'COMPONENTS'))==norm(sec(b,'COMPONENTS'))
assert norm((B/'routed.v').read_text())==norm((D/'target.v').read_text())
p=json.loads((D/'physical_identity.json').read_text());assert p['exact_positions_orientations']and len(p['changed_masters'])==173
assert len(json.loads((D/'vt_contract.json').read_text()))==30
g=json.loads((D/'GDS_scope/library_cell_gds_geometry.json').read_text());assert len(g['cells'])==30
for c in g['cells']:assert {(x['layer'],x['datatype'])for x in c['differences']}==({(98,0)} if c['vt']=='L' else {(97,0)})
v=json.loads((D/'GDS_scope/vt_overlap_evidence.json').read_text());assert v['overlap_count']==0 and v['gds_sha256']==sha(D/'GDS_scope/bundle.gds')
for p in (D/'mapped.log',D/'liberty_model/mapped.log',R/'mapped_replay.log'):assert 'PASS PIPE=2 retired=1563 register_values_checked=50016 total_cycles=16065' in p.read_text()
for d in (D,R):assert (d/'supplemental_drc.txt').stat().st_size==0 and (d/'direct_drc.exit').read_text().strip()=='0'
for f,x in ((2347,0.045769),(2348,-0.135697)):
 s=(R/f'audit_{f}.log').read_text();assert list(map(float,re.findall(r'worst slack ([\d.-]+)',s)))==[x,0.791422]
 assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
 assert 'Found 9 unannotated drivers.' in s and 'Found 0 partially unannotated drivers.' in s
 if f==2347:assert 'tns 0.000000' in s
assert set((R/'routed.unloaded.txt').read_text().splitlines())=={f'clkload{i}/Y'for i in range(9)}
assert 'TIED_OUTPUT {mem_addr[0]}' in (R/'audit_constants.log').read_text()and 'TIED_OUTPUT {mem_addr[1]}' in (R/'audit_constants.log').read_text()
print('PASS 2347 MHz: exact independent reconstruct + extract (SPEF identical except timestamp), native supplemental DRC zero twice, 30 same-geometry VT library cell pairs, threshold overlap zero, 50,016 mapped architectural state values in two functional models and repeat. No fresh full detailed route, full GDS, foundry signoff or silicon measurement.')
