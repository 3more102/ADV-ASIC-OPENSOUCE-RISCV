import json,copy,collections,pathlib
D=pathlib.Path(__file__).resolve().parent
src=pathlib.Path('/tmp/RISCV_DATA_PACKAGE/FPGA/native/wrapped.json')
j=json.loads(src.read_text())
mn,m=next((k,v) for k,v in j['modules'].items() if k.startswith('$paramod\\riscv_core'))
cells=m['cells'];consumer=collections.defaultdict(list);drivers={}
for n,c in cells.items():
 for p,bits in c['connections'].items():
  d=c['port_directions'].get(p)
  for i,b in enumerate(bits):
   if not isinstance(b,int):continue
   if d=='input':consumer[b].append((n,p,i))
   elif d=='output':drivers[b]=(n,p,i)
# Map each exact bank FF D cell to its data bit; no assumptions about placement.
bankff={}
for side in ['a','b']:
 for bank in range(4):
  for bit,q in enumerate(m['netnames'][f'bank_{side}[{bank}]']['bits']):
   if q in drivers:
    n,p,i=drivers[q]
    if cells[n]['type'].startswith('FD'):bankff[n]=(side,bank,bit)
def destination_bits(n):
 seen=set();todo=[n];result=set()
 while todo:
  u=todo.pop()
  if u in seen:continue
  seen.add(u)
  c=cells[u]
  if c['type'].startswith('FD'):
   if u in bankff:result.add(bankff[u])
   continue
  # Pure combinational mapped LUTs only. No clocked or hard macro traversal.
  if not c['type'].startswith(('LUT','MUXF','INV','BUF')):continue
  for p,bits in c['connections'].items():
   if c['port_directions'].get(p)!='output':continue
   for b in bits:
    if isinstance(b,int):todo.extend(n for n,p,i in consumer.get(b,[]))
 return result
mx=max(b for v in m['netnames'].values() for b in v['bits'] if isinstance(b,int))
mx=max(mx,max(b for c in cells.values() for v in c['connections'].values() for b in v if isinstance(b,int)))
plans=[]
for side,name in [('a','r1_sel_q'),('b','r2_sel_q')]:
 for off,b in enumerate(m['netnames'][name]['bits'],1):
  bank=off//8
  if bank!=2:continue
  if b not in drivers:continue
  n,p,i=drivers[b];c=cells[n]
  if c['type']!='FDRE' or p!='Q' or len(c['connections']['Q'])!=1:continue
  moved=[];dest_groups=collections.Counter()
  for sn,sp,si in consumer[b]:
   dst=destination_bits(sn)
   if len(dst)==1:
    a,z,bit=next(iter(dst))
    if a==side and z==bank:
     dest_groups[bit//16]+=1
     if bit>=16:moved.append((sn,sp,si,bit))
  if not 12<=len(moved)<=20:continue
  mx+=1;clone=copy.deepcopy(c);clone['connections']['Q']=[mx]
  clone_name=n+'__upper16';cells[clone_name]=clone
  m['netnames'][f'{name}_upper16[{off}]']={'hide_name':0,'bits':[mx],'attributes':{}}
  for sn,sp,si,bit in moved:
   assert cells[sn]['connections'][sp][si]==b;cells[sn]['connections'][sp][si]=mx
  plans.append(dict(old=n,clone=clone_name,old_net=b,new_net=mx,select=name,index=off,bank=bank,original_fanout=len(consumer[b]),moved=len(moved),exact_same_inputs=all(c['connections'][p]==clone['connections'][p] for p in ['C','D','CE','R']),moved_sinks=moved))
print('cloned',len(plans),'select FFs; moved',sum(p['moved'] for p in plans),'exact sink ports')
assert all(p['exact_same_inputs'] for p in plans) and len(plans)>0
(D/'clone_evidence.json').write_text(json.dumps(plans,indent=2))
(D/'wrapped.json').write_text(json.dumps(j))
