import json,copy,hashlib,sys
from pathlib import Path
p=Path(sys.argv[1]);j=json.loads((p/'FPGA/spec_capture/wrapped.json').read_bytes())
m=next(v for k,v in j['modules'].items() if 'riscv_core' in k)
routes=json.loads((p/'FPGA/spec_capture/native196/routed.json').read_bytes())['modules']['top']['cells']
sources=['$auto$ff.cc:337:slice$5781','$abc$101114$lut$aiger101113$4223','$abc$101114$lut$aiger101113$4227','$abc$101114$lut$aiger$o1149','$auto$ff.cc:337:slice$6759']
orig=copy.deepcopy(j);e={}
for k in sources:
 c=m['cells'][k];assert 'BEL' not in c['attributes']
 old=routes['u.'+k]['attributes']['NEXTPNR_BEL'];new='SLICE_X97Y130/AFF' if k==sources[0] else old
 c['attributes']['BEL']=new;e[k]={'old':old,'new':new,'type':c['type']}
assert len({v['new'] for v in e.values()})==5
Path('anchored.json').write_text(json.dumps(j))
for k in sources:del m['cells'][k]['attributes']['BEL']
assert j==orig
Path('anchor_contract.json').write_text(json.dumps({'placement_only':True,'inverse_exact_object':True,'original_sha256':hashlib.sha256((p/'FPGA/spec_capture/wrapped.json').read_bytes()).hexdigest(),'anchors':e},indent=2))
print('PASS exact inverse and five fixed chain sites')
