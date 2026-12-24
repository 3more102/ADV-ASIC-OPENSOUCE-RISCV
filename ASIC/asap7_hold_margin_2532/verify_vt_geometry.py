from pathlib import Path
import re,json,hashlib
D=Path(__file__).resolve().parent;P=D.parent.parent;B=P/'ASIC/asap7_leaf_rebalance_2532'
old=(B/'routed.def').read_text();new=(D/'routed.def').read_text()
pairs={'_08440_':('XOR2x1_ASAP7_75t_L','XOR2x1_ASAP7_75t_R'),'_12461_':('DFFHQx4_ASAP7_75t_SL','DFFHQx4_ASAP7_75t_L'),'_12445_':('DFFHQx4_ASAP7_75t_SL','DFFHQx4_ASAP7_75t_L'),'_12466_':('DFFHQx4_ASAP7_75t_SL','DFFHQx4_ASAP7_75t_L')}
for n,(a,b) in pairs.items():
 assert old.count(f'- {n} {a} ')==1
 old=old.replace(f'- {n} {a} ',f'- {n} {b} ')
assert old==new,'DEF changed beyond master names'
ov=(B/'routed.v').read_text();nv=(D/'routed.v').read_text()
for n,(a,b) in pairs.items():
 assert ov.count(f'{a} {n} (')==1
 ov=ov.replace(f'{a} {n} (',f'{b} {n} (')
assert ov==nv
# Exact signal geometry library evidence: prior L/SL geometry checks compared each against RVT.
g=json.loads((P/'ASIC/asap7_route_preserving_2500/GDS_scope/library_cell_gds_geometry.json').read_text())
contracts=json.loads((P/'ASIC/asap7_route_preserving_2500/vt_contract.json').read_text())
required=[('XOR2x1_ASAP7_75t_R','XOR2x1_ASAP7_75t_L',98),('DFFHQx4_ASAP7_75t_R','DFFHQx4_ASAP7_75t_L',98),('DFFHQx4_ASAP7_75t_R','DFFHQx4_ASAP7_75t_SL',97)]
for r,l,layer in required:
 c=next(x for x in contracts if x['rvt']==r and x['low']==l)
 assert c['signal_lef_same_except_threshold_implant']
 v=next(x for x in g['cells'] if x['rvt']==r and x['low']==l)
 assert all(x['layer']==layer for x in v['differences'])
 print('PASS prior pinned logic, signal LEF and GDS geometry contract',r,l)
print('PASS exact full DEF net/pin/location geometry and mapped netlist except 4 VT masters')
