#!/usr/bin/env python3
from pathlib import Path
import hashlib,json,re
P=Path(__file__).resolve().parents[1];D=P/'ASIC/asap7_route_preserving_2500';Q=P/'Verification/asap7_route_preserving_2500_replay';B=P/'ASIC/asap7_route_preserving_2490';F=P/'FPGA/spec_capture';e=json.loads((P/'Verification/20261224_0155_asap7_route_preserving_2500_Evidence.json').read_text());f=json.loads((P/'Verification/20261224_0145_fpga_spec195_Evidence.json').read_text());sha=lambda p:hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
for d,k in [(D,'native_hashes'),(Q,'replay_hashes')]:
 for n,h in e[k].items():assert sha(d/n)==h,n
for n,h in f['hashes'].items():assert sha(F/n)==h,n
for n in ('routed.odb','routed.v','routed.def'):assert sha(D/n)==sha(Q/n),n
normspef=lambda p:re.sub(rb'^\*DATE[^\n]*\n',b'',p.read_bytes(),flags=re.M)
assert normspef(D/'routed.spef')==normspef(Q/'routed.spef')
norm=lambda s:re.sub(r'(_ASAP7_75t)_(?:R|L|SL)\b',r'\1_VT',s);sec=lambda s,n:re.search(r'^'+n+r'\b.*?^END '+n+r'\b',s,re.M|re.S).group();a=(B/'routed.def').read_text();b=(D/'routed.def').read_text()
for n in ('PINS','NETS'):assert sec(a,n)==sec(b,n)
assert norm(sec(a,'COMPONENTS'))==norm(sec(b,'COMPONENTS'));assert norm((B/'routed.v').read_text())==norm((D/'routed.v').read_text());assert not (P/'ASIC/asap7_fresh_readyclone_2477/routed.drc').stat().st_size
p=json.loads((D/'physical_identity.json').read_text());assert p['pins_nets_exact'] and p['placements_orientation_exact'] and len(p['changed_masters'])==16
for d in D,Q:
 assert not (d/'supplemental_drc.txt').stat().st_size and (d/'direct_drc.exit').read_text().strip()=='0'
 assert 'register_values_checked=50016 total_cycles=17628' in (d/'mapped.log').read_text();a=(d/'audit_2500.log').read_text();b=(d/'audit_2501.log').read_text();u=set(re.search(r'Found 97 unannotated drivers\.\n(.*?)Found 0 partially',a,re.S).group(1).split());assert len(u)==97 and u<=set((d/'routed.unloaded.txt').read_text().splitlines());assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in a and 'worst slack 0.128827' in a and 'worst slack 0.389813' in a and 'tns 0.000000' in a and 'worst slack -0.031128' in b;assert 'TIED_OUTPUT {mem_addr[0]}' in (d/'constants.log').read_text() and 'TIED_OUTPUT {mem_addr[1]}' in (d/'constants.log').read_text()
v=json.loads((D/'GDS_scope/vt_overlap_evidence.json').read_text());assert v['overlap_count']==0 and v['gds_sha256']==sha(D/'GDS_scope/bundle.gds');g=json.loads((D/'GDS_scope/library_cell_gds_geometry.json').read_text());assert len(g['cells'])==92
for c in g['cells']:assert {(x['layer'],x['datatype']) for x in c['differences']}==({(98,0)} if c['vt']=='L' else {(97,0)})
assert json.loads((F/'native195/audit.json').read_text())==json.loads((F/'replay195/audit.json').read_text());x=json.loads((F/'native195/audit.json').read_text());assert x['timing_complete_internal'] and x['ff_expected']==x['ff_observed']==4435 and x['mhz']==195.08389282226562 and x['constraint']==195.0078125
assert len({sha(F/y/'routed.fasm') for y in ('native192','replay192','native195','replay195')})==1;assert 'register_values_checked=50016' in (F/'mapped.log').read_text() and 'PASS 20000 cycle protocol equivalence' in (F/'miter.log').read_text();s=json.loads((F/'replay195/critical_sdf_crosscheck.json').read_text());assert len(s['routing_arcs'])==4 and all(x['report_delay_ps']==x['native_sdf_typ_ps'] for x in s['routing_arcs']) and s['sdf_sha256']==sha(F/'replay195/routed.sdf')
print('PASS ASIC 2500 MHz route-preserving exact reconstruction, native/replay supplemental DRC0 and mapped test; FPGA 195.0838928 native internal max, strict195.0078125 PASS, 4435 points, exact FASM/SDF and mapped state.')
