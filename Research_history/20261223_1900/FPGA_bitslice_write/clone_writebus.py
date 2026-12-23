import json,copy,collections,pathlib
D=pathlib.Path(__file__).resolve().parent
src=pathlib.Path('/tmp/fpga_bankselect_bitslice/wrapped.json')
j=json.loads(src.read_text());m=next(v for k,v in j['modules'].items() if k.startswith('$paramod\\riscv_core'));cells=m['cells'];cons=collections.defaultdict(list);drv={}
for n,c in cells.items():
 for p,bs in c['connections'].items():
  direction=c['port_directions'].get(p)
  for i,b in enumerate(bs):
   if isinstance(b,int):
    if direction=='input':cons[b].append((n,p,i))
    elif direction=='output':drv[b]=(n,p,i)
dest={}
for reg in range(1,32):
 for bit,q in enumerate(m['netnames'][f'regs[{reg}]']['bits']):
  if q in drv:
   n,p,i=drv[q];dest[n]=(reg,bit)
mx=max(b for c in cells.values() for p,bs in c['connections'].items() for b in bs if isinstance(b,int));plans=[]
for bit,b in enumerate(m['netnames']['result_q']['bits']):
 n,p,i=drv[b];c=cells[n];assert c['type']=='FDRE' and p=='Q'
 moved=[(sn,sp,si,*dest[sn]) for sn,sp,si in cons[b] if sp=='D' and sn in dest and dest[sn][0]>=16 and dest[sn][1]==bit]
 assert len(moved)==16,(bit,len(moved))
 mx+=1;clone=copy.deepcopy(c);clone['connections']['Q']=[mx];clone_name=n+'__write_upperbank';cells[clone_name]=clone
 m['netnames'][f'result_q_upperbank[{bit}]']={'hide_name':0,'bits':[mx],'attributes':{}}
 for sn,sp,si,reg,dbit in moved:
  assert cells[sn]['connections'][sp][si]==b;cells[sn]['connections'][sp][si]=mx
 plans.append(dict(old=n,clone=clone_name,new_net=mx,bit=bit,original_fanout=len(cons[b]),moved_sinks=moved,exact_same_inputs=all(c['connections'][p]==clone['connections'][p] for p in ['C','D','CE','R'])))
assert len(plans)==32 and all(p['exact_same_inputs'] for p in plans)
(D/'clone_write_evidence.json').write_text(json.dumps(plans,indent=2));(D/'wrapped.json').write_text(json.dumps(j));print('cloned 32 write result FFs, moved',sum(len(p['moved_sinks']) for p in plans),'exact D pins')
