#!/usr/bin/env python3
import copy,hashlib,itertools,json,sys
from collections import defaultdict
from pathlib import Path
p=Path(sys.argv[1]); src=(p/'wrapped.json').read_bytes(); obj=json.loads(src); old=copy.deepcopy(obj)
m=next(v for k,v in obj['modules'].items() if 'riscv_core' in k)
c=m['cells']; n=m['netnames']; drv={}; loads=defaultdict(list)
for k,v in c.items():
 for pin,bs in v['connections'].items():
  for b in bs:
   if not isinstance(b,int):continue
   if v['port_directions'][pin]=='output':
    assert b not in drv,(b,k);drv[b]=(k,pin)
   else:loads[b].append((k,pin))
state=n['state']['bits']; live=[q for q in state if q in drv]; qop=n['op_load']['bits'][0]
qstate=state[2]; result=set(n['result_q']['bits'])
assert (qstate,qop)==(351,350) and len(live)==11 and len(state)==12
assert state[8] not in drv and not loads[state[8]]
def ff(q):
 v=c[drv[q][0]];assert v['type'] in ('FDRE','FDSE');return v
def terms(q):
 return [bs[0] for k,bs in ff(q)['connections'].items() if k in ('D','CE','R','S')]
def leaves(b):
 if b in ('0','1'):return set()
 v=c[drv[b][0]] if b in drv else None
 if v and v['type'].startswith('LUT'):
  return set().union(*(leaves(bs[0]) for k,bs in v['connections'].items() if k.startswith('I')))
 return {b}
def ev(b,vals):
 if b in ('0','1'):return int(b)
 if b in vals:return vals[b]
 v=c[drv[b][0]];assert v['type'].startswith('LUT'),(b,v['type'])
 i=sum(ev(bs[0],vals)<<int(k[1:]) for k,bs in v['connections'].items() if k.startswith('I'))
 x=(int(v['parameters']['INIT'],2)>>i)&1;vals[b]=x;return x
def step(q,vals):
 v=ff(q);w=v['connections'];reset=w['R' if v['type']=='FDRE' else 'S'][0]
 if ev(reset,vals):return int(v['type']=='FDSE')
 return ev(w['D'][0],vals) if ev(w['CE'][0],vals) else vals[q]
assert len(result)==32
assert all(ff(q)['type']=='FDRE' and ff(q)['connections']['CE']==[3812] and ff(q)['connections']['R']==['0'] for q in result)
assert ff(qop)['connections']['CE']==[state[0]] and ff(qop)['connections']['R']==['0']
assert all(ff(q)['connections']['C']==ff(qop)['connections']['C'] for q in live+list(result))
ls=set().union(*(leaves(b) for q in live for b in terms(q)))
controls=sorted((ls-set(live))|{qop})
assert controls==[3,4,137,190,195,350,591,789,790,791,1320,1334,1399]
qreset=n['reset']['bits'][0]; rc=0
# Reset establishes onehot0 from arbitrary prior register values.
for q in live:
 supp=sorted(set().union(*(leaves(b) for b in terms(q)))-{qreset})
 for comb in itertools.product((0,1),repeat=len(supp)):
  vals=dict(zip(supp,comb));vals[qreset]=1
  assert step(q,vals)==int(q==state[0]);rc+=1
# Overapproximate input/control combinations and allow arbitrary op_load
# update at FETCH (its actual mapped CE); no opcode legality assumption.
count=ce_count=invariant=0
for hot in [None]+live:
 for comb in itertools.product((0,1),repeat=len(controls)):
  base=dict(zip(controls,comb));base.update({q:int(q==hot) for q in live})
  if base[qstate] and not base[qop]:continue # inductive invariant
  vals=base.copy();new={q:step(q,vals) for q in live}
  assert sum(new.values())<=1
  for opnext in ((0,1) if base[state[0]] else (base[qop],)):
   assert not new[qstate] or opnext;invariant+=1
  if ev(3812,base.copy()):
   assert base[qstate]==base[qop];ce_count+=1
  count+=1
assert (count,invariant,ce_count,rc)==(94208,102400,6144,2132)
# Only replace direct load pins whose complete downstream combinational
# reachability ends exclusively at D of one or more result_q FDREs.
outputs={b for v in m['ports'].values() if v['direction']!='input' for b in v['bits']}
def sinks(k):
 todo=[b for pin,bs in c[k]['connections'].items() if c[k]['port_directions'][pin]=='output' for b in bs]
 seen=set();out=set()
 while todo:
  b=todo.pop()
  if b in seen:continue
  seen.add(b)
  if b in outputs:out.add(('MODULE_OUTPUT','PORT',()))
  for l,pin in loads[b]:
   v=c[l]
   if v['type'].startswith('LUT'):
    todo.extend(b for p,bs in v['connections'].items() if v['port_directions'][p]=='output' for b in bs)
   else:out.add((l,pin,tuple(v['connections'].get('Q',[]))))
 return out
moved=[]; endpoints=set()
for k,pin in loads[qstate]:
 if not c[k]['type'].startswith('LUT'):continue
 sk=sinks(k)
 if sk and all(pi=='D' and len(qs)==1 and qs[0] in result for _,pi,qs in sk):
  moved.append((k,pin));endpoints|={qs[0] for _,_,qs in sk}
assert len(loads[qstate])==38 and len(loads[qop])==5 and len(moved)==34 and endpoints==result
assert ('$abc$101114$lut$aiger101113$4223','I2') in moved
for k,pin in moved:
 assert c[k]['connections'][pin]==[qstate]
 c[k]['connections'][pin]=[qop]
# Serialize and prove complete structural inverse before optionally writing.
cand=json.dumps(obj,separators=(',',':')).encode()+b'\n'
for k,pin in moved:c[k]['connections'][pin]=[qstate]
assert obj==old
e={'old_sha256':hashlib.sha256(src).hexdigest(),'candidate_sha256':hashlib.sha256(cand).hexdigest(),'state_bit':qstate,'op_load_bit':qop,'moved_pins':moved,'exclusive_result_D_endpoints':len(endpoints),'state_fanout_before':38,'state_fanout_after':4,'op_load_fanout_before':5,'op_load_fanout_after':39,'reset_truth_cases':rc,'onehot0_transition_cases':count,'invariant_successors':invariant,'enabled_result_cases':ce_count,'structural_inverse':True}
print(json.dumps(e,indent=2))
if '--write' in sys.argv:
 Path('wrapped.json').write_bytes(cand);Path('eco_evidence.json').write_text(json.dumps(e,indent=2)+'\n')
