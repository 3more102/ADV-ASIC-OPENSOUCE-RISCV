from pathlib import Path
import json,re,hashlib,sys
P=Path(sys.argv[1]);D=Path(__file__).resolve().parent;B=P/'ASIC/asap7_dummy_load_2536'
pairs={'hold1':('BUFx2_ASAP7_75t_R','BUFx2_ASAP7_75t_L'),'_12467_':('DFFHQx4_ASAP7_75t_SL','DFFHQx4_ASAP7_75t_L'),'_10141_':('AO21x1_ASAP7_75t_SL','AO21x1_ASAP7_75t_L'),'_11506_':('DFFHQx4_ASAP7_75t_SL','DFFHQx4_ASAP7_75t_L'),'hold198':('BUFx2_ASAP7_75t_R','BUFx2_ASAP7_75t_L'),'hold4':('BUFx2_ASAP7_75t_R','BUFx2_ASAP7_75t_L')}
old=(B/'routed.def').read_text();new=(D/'routed.def').read_text()
ov=(B/'routed.v').read_text();nv=(D/'routed.v').read_text()
for n,(a,b) in pairs.items():
    assert old.count(f'- {n} {a} ')==1
    old=old.replace(f'- {n} {a} ',f'- {n} {b} ')
    assert ov.count(f'{a} {n} (')==1
    ov=ov.replace(f'{a} {n} (',f'{b} {n} (')
assert old==new and ov==nv
g=json.loads((P/'ASIC/asap7_route_preserving_2500/GDS_scope/library_cell_gds_geometry.json').read_text())
c=json.loads((P/'ASIC/asap7_route_preserving_2500/vt_contract.json').read_text())
required={('BUFx2_ASAP7_75t_R','BUFx2_ASAP7_75t_L',98),('DFFHQx4_ASAP7_75t_R','DFFHQx4_ASAP7_75t_L',98),('DFFHQx4_ASAP7_75t_R','DFFHQx4_ASAP7_75t_SL',97),('AO21x1_ASAP7_75t_R','AO21x1_ASAP7_75t_L',98),('AO21x1_ASAP7_75t_R','AO21x1_ASAP7_75t_SL',97)}
for r,l,layer in sorted(required):
    a=next(x for x in c if x['rvt']==r and x['low']==l);assert a['signal_lef_same_except_threshold_implant']
    v=next(x for x in g['cells'] if x['rvt']==r and x['low']==l)
    assert all(x['layer']==layer for x in v['differences'])
    print('PASS prior pinned signal LEF/GDS contract',r,l)
print('PASS same DEF and mapped Verilog except six exact VT masters')
