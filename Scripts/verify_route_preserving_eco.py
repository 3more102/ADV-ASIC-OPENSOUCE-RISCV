#!/usr/bin/env python3
"""Verify the route-preserving 2195 MHz proof. NOT a fresh detailed-router or full GDS signoff claim."""
from pathlib import Path
import re,hashlib,json
P=Path(__file__).resolve().parents[1];D=P/'ASIC/asap7_route_preserving_2195';R=P/'Verification/asap7_route_preserving_2195_replay';B=P/'ASIC/asap7_mixed_2116';E=P/'Verification/20261223_2100_asap7_route_preserving_2195_Evidence.json';e=json.loads(E.read_text())
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
for n,h in e['native_hashes'].items():assert sha(D/n)==h,n
for n,h in e['replay_hashes'].items():assert sha(R/n)==h,n
for ext in ('odb','spef','v'):assert sha(D/f'target.{ext}')==sha(R/f'routed.{ext}')
assert (B/'routed.drc').stat().st_size==0 # source detailed route; not a new-run report
norm=lambda s:re.sub(r'(_ASAP7_75t)_[RL]\b',r'\1_VT',s)
assert norm((B/'routed.v').read_text())==norm((D/'target.v').read_text())
p=(D/'previous.def').read_text();q=(D/'target.def').read_text();sec=lambda s,k:re.search(r'^'+k+r'\b.*?^END '+k+r'\b',s,re.S|re.M).group(0)
for k in ('PINS','NETS'):assert sec(p,k)==sec(q,k)
assert norm(sec(p,'COMPONENTS'))==norm(sec(q,'COMPONENTS'))
contracts=json.loads((D/'lvt_contract.json').read_text());assert len(contracts)==10 and all(c['signal_lef_same_except_threshold_implant'] for c in contracts)
g=json.loads((D/'GDS_scope/library_cell_gds_geometry.json').read_text());assert len(g['cells'])==10 and all(all((v['layer'],v['datatype'])==(98,0) for v in c['differences']) for c in g['cells'])
vt=json.loads((D/'GDS_scope/vt_overlap_evidence.json').read_text());assert vt['overlap_count']==0 and vt['gds_sha256']==sha(D/'GDS_scope/bundle.gds')
for d in (D,R):
 assert (d/'supplemental_drc.txt').stat().st_size==0
 assert 'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles=16065' in (d/'mapped.log').read_text()
assert 'register_values_checked=50016' in (D/'mapped_state.log').read_text() and 'register_values_checked=50016' in (R/'liberty_model/mapped.log').read_text()
for f,w in [(2195,0.077591),(2196,-0.129854)]:
 s=(R/f'audit_{f}.log').read_text();v=list(map(float,re.findall(r'worst slack ([\d.-]+)',s)));assert v==[w,2.941605]
 assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
 if f==2195:assert 'tns 0.000000' in s and 'Found 9 unannotated drivers.' in s and 'Found 0 partially unannotated drivers.' in s
assert (D/'direct_drc.exit').read_text().strip()=='0' and (R/'supplemental_drc.exit').read_text().strip()=='0'
print('PASS 2195 MHz route-preserving ECO: exact normalized logical/physical geometry, extracted timing + independent replay, 2 native supplemental DRC checks, actual mapped function, LVT-only cell GDS XOR, VT.AUX.2 zero. Original 2116 detailed route identical geometry; no fresh detailed route or full GDS/LVS/signoff claim.')

assert 'PASS FPGA wrapper PIPE=2 retired=1563 register_values_checked=50016' in (P/'Verification/fpga_mapped_state_audit/mapped.log').read_text()
print('PASS 50,016 actual register checks on selected mapped FPGA wrapper.')
