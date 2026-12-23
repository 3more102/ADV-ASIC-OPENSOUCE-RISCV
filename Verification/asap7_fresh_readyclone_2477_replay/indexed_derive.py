import re,json,gzip,hashlib,pathlib
P=pathlib.Path('/tmp/RISCV_DATA_PACKAGE/Research_history/20261223_1830/ASAP7_pilot/platform');M=pathlib.Path('multiVT');D=pathlib.Path('.')
net=(D/'target.v').read_text();types=sorted(set(re.findall(r'^\s*(\w+_ASAP7_75t_(?:L|SL))\s+\S+\s*\(',net,re.M)))
def texts(v):
 return [(p,gzip.open(p,'rt').read() if p.suffix=='.gz' else p.read_text()) for p in sorted((M/'lib/NLDM').glob(f'*_{v}VT_TT*'))]
libs={v:texts(v) for v in ['R','L','SL']}
indices={v:{} for v in libs}
for v,seq in libs.items():
 for p,t in seq:
  for m in re.finditer(r'\bcell\s*\(\s*(\w+)\s*\)\s*\{',t):
   assert m.group(1) not in indices[v];indices[v][m.group(1)]=(p,t,m.end())
def block(text,n):
 m=re.search(r'\bcell\s*\(\s*'+re.escape(n)+r'\s*\)\s*\{',text);assert m
 i=m.end();start=i;level=1
 while level:
  ch=text[i];level+=ch=='{';level-=ch=='}';i+=1
 return text[start:i-1]
def logic(s):return sorted(re.findall(r'\b(function|next_state|clocked_on|clear|preset|clear_preset_var1|clear_preset_var2)\s*:\s*([^;]+);',s))
lefs={v:((P if v=='R' else M)/f'lef/asap7sc7p5t_28_{v}_1x_220121a.lef').read_text() for v in ['R','L','SL']}
def lef(s,n):
 m=re.search(r'^MACRO '+re.escape(n)+r'\n(.*?)^END '+re.escape(n)+r'$',s,re.M|re.S);assert m
 # Implant naming only; signal pin and obstruction geometry exact.
 return re.sub(r'\b(?:R|L|SL)VT([NP])\b',r'VT\1',m.group(1).replace(n,'CELL'))
models={p.name:p.read_text() for p in (P/'verilog/stdcell').glob('*_RVT_TT_*.v') if '_SEQ_' not in p.name};models['sanitized_SEQ']=pathlib.Path('asap7_SEQ_for_icarus.v').read_text()
mod_index={}
for name,t in models.items():
 for m in re.finditer(r'\bmodule\s+(\w+)\b.*?\bendmodule\b',t,re.S):
  assert m.group(1) not in mod_index;mod_index[m.group(1)]=(name,m)
libhash={p:hashlib.sha256(p.read_bytes()).hexdigest() for vv in libs.values() for p,t in vv}
proof=[];out=['// Functional aliases derived from matching pinned Liberty and LEF contracts.','`timescale 1ns/10ps']
for low in types:
 vt=low.rsplit('_',1)[1];r=low.rsplit('_',1)[0]+'_R';entries={}
 for v,n in [('R',r),(vt,low)]:
  p,t,i=indices[v][n];start=i;level=1
  while level:
   ch=t[i];level+=ch=='{';level-=ch=='}';i+=1
  entries[v]=(p,t[start:i-1])
 rc=logic(entries['R'][1]);lc=logic(entries[vt][1]);assert rc==lc and rc,(r,low)
 assert lef(lefs['R'],r)==lef(lefs[vt],low),(r,low)
 file,m=mod_index[r];out.append(m.group(0).replace(r,low));proof.append(dict(rvt=r,low=low,vt=vt,logic_contract=rc,signal_lef_same_except_threshold_implant=True,source_model=file,liberty_sha256={v:libhash[p] for v,(p,_) in entries.items()}))
(D/'VT_functional_aliases.v').write_text('\n\n'.join(out)+'\n');(D/'vt_contract.json').write_text(json.dumps(proof,indent=2));print('PASS',len(proof),'Liberty logic and LEF equivalent except threshold implant')
