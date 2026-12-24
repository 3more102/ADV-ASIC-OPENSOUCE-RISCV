import json,copy,re
from pathlib import Path
import sys
p=Path(sys.argv[1])/ 'FPGA/spec_capture'
obj=json.loads((p/'wrapped.json').read_text()); old=copy.deepcopy(obj)
m=next(v for k,v in obj['modules'].items() if 'riscv_core' in k);c=m['cells']; r=json.loads((p/'native196/routed.json').read_text())['modules']['top']['cells']
orig='$auto$ff.cc:337:slice$5781'; name='state2_local_clone'; q=c[orig]['connections']['Q'][0]; assert q==351 and c[orig]['type']=='FDRE'
allbits=[b for v in c.values() for bs in v['connections'].values() for b in bs if isinstance(b,int)]+[b for n in m['netnames'].values() for b in n['bits'] if isinstance(b,int)]+[b for n in m['ports'].values() for b in n['bits'] if isinstance(b,int)]
new=max(allbits)+1; assert new==4978
loads=[]
for k,v in c.items():
 for pin,bits in v['connections'].items():
  if v['port_directions'][pin]=='input' and q in bits:
   bel=r['u.'+k]['attributes']['NEXTPNR_BEL'];y=int(re.match(r'SLICE_X\d+Y(\d+)/',bel).group(1));loads.append((k,pin,bel,y))
low=[a for a in loads if a[3]<=135];assert len(loads)==38 and len(low)==19
c[name]=copy.deepcopy(c[orig]);c[name]['connections']['Q']=[new];c[name]['hide_name']=0
m['netnames']['state2_local_q']={'hide_name':0,'bits':[new],'attributes':{}}
for k,pin,_,y in low:c[k]['connections'][pin]=[new if b==q else b for b in c[k]['connections'][pin]]
Path('wrapped.json').write_text(json.dumps(obj,separators=(',',':'))+'\n');Path('partition.json').write_text(json.dumps({'original':orig,'clone':name,'old_bit':q,'new_bit':new,'load_count':len(loads),'moved':low},indent=2)+'\n')
for k,pin,_,y in low:c[k]['connections'][pin]=[q if b==new else b for b in c[k]['connections'][pin]]
del c[name];del m['netnames']['state2_local_q'];assert obj==old
print('PASS exact structural inverse, clone identical clock/data/control/INIT, 19/19 fanout partition')
