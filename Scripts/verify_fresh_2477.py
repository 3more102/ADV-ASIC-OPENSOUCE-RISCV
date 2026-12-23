#!/usr/bin/env python3
from pathlib import Path
import hashlib,json,re
P=Path(__file__).resolve().parents[1];D=P/'ASIC/asap7_fresh_readyclone_2477';Q=P/'Verification/asap7_fresh_readyclone_2477_replay';e=json.loads((P/'Verification/20261224_0110_asap7_fresh_readyclone_2477_Evidence.json').read_text())
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
for d,k in [(D,'native_hashes'),(Q,'replay_hashes')]:
 for n,h in e[k].items():assert sha(d/n)==h,n
for n in ['routed.odb','routed.v','routed.def']:assert sha(D/n)==sha(Q/n)
norm=lambda p:re.sub(rb'^\*DATE[^\n]*\n',b'',p.read_bytes(),flags=re.M)
assert norm(D/'routed.spef')==norm(Q/'routed.spef')
assert (D/'routed.drc').stat().st_size==0
assert re.findall(r'Number of violations = (\d+)',(D/'route.log').read_text())==['137','5','5','0']
for d in (D,Q):
 assert (d/'supplemental_drc.txt').stat().st_size==0 and (d/'direct_drc.exit').read_text().strip()=='0'
 assert 'PASS PIPE=2 retired=1563 register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text()
 assert {f'clkload{i}/Y' for i in range(97)} <= set((d/'routed.unloaded.txt').read_text().splitlines())
 for f,x in [(2477,.100545),(2478,-.062381)]:
  s=(d/f'audit_{f}.log').read_text();assert list(map(float,re.findall(r'worst slack ([\d.-]+)',s)))==[x,3.018114]
  assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
  assert 'Found 97 unannotated drivers.' in s and 'Found 0 partially unannotated drivers.' in s
  if f==2477:assert 'tns 0.000000' in s
 c=(d/'audit_constants.log').read_text();assert 'TIED_OUTPUT {mem_addr[0]}' in c and 'TIED_OUTPUT {mem_addr[1]}' in c
assert 'ROUTING_OBSTRUCTIONS 0' in (D/'audit_geometry.log').read_text() and 'OUTPUT_PC_CLONES_CONNECTED 32' in (D/'audit_geometry.log').read_text() and 'READY_OUTPUT_CLONE_CONNECTED 1' in (D/'audit_geometry.log').read_text()
vt=json.loads((D/'GDS_scope/vt_overlap_evidence.json').read_text());assert vt['overlap_count']==0 and vt['gds_sha256']==sha(D/'GDS_scope/bundle.gds')
g=json.loads((D/'GDS_scope/library_cell_gds_geometry.json').read_text());assert len(g['cells'])==91
for c in g['cells']:assert {(x['layer'],x['datatype']) for x in c['differences']}==({(98,0)} if c['vt']=='L' else {(97,0)})
print('PASS 2477 MHz fresh detailed route + extracted timing, native and replay direct DRC0, geometry and mapped function. No full second PnR reconstruction or full GDS/PDN/LVS/MCMM/silicon claim.')
