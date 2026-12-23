import re,json,gzip,hashlib,pathlib
P=pathlib.Path('/tmp/RISCV_DATA_PACKAGE/Research_history/20261223_1830/ASAP7_pilot/platform');M=pathlib.Path('platform');D=pathlib.Path('.')
net=(D/'target.v').read_text();types=sorted(set(re.findall(r'^\s*(\w+_ASAP7_75t_L)\s+\S+\s*\(',net,re.M)));assert len(types)==10
def texts(v):
 return [(p,gzip.open(p,'rt').read() if p.suffix=='.gz' else p.read_text()) for p in sorted((M/'lib/NLDM').glob(f'*_{v}VT_TT*'))]
libs={v:texts(v) for v in ['R','L']}
def block(text,n):
 m=re.search(r'\bcell\s*\(\s*'+re.escape(n)+r'\s*\)\s*\{',text);assert m
 i=m.end();start=i;level=1
 while level:
  ch=text[i];level+=ch=='{';level-=ch=='}';i+=1
 return text[start:i-1]
def contract(s):return sorted(re.findall(r'\b(function|next_state|clocked_on|clear|preset|clear_preset_var1|clear_preset_var2)\s*:\s*([^;]+);',s))
Rlef=(P/'lef/asap7sc7p5t_28_R_1x_220121a.lef').read_text();Llef=(M/'lef/asap7sc7p5t_28_L_1x_220121a.lef').read_text()
def lef(s,n):
 m=re.search(r'^MACRO '+re.escape(n)+r'\n(.*?)^END '+re.escape(n)+r'$',s,re.M|re.S);assert m
 return re.sub(r'\b[RL]VT([NP])\b',r'VT\1',m.group(1).replace(n,'CELL'))
models={p.name:p.read_text() for p in (P/'verilog/stdcell').glob('*_RVT_TT_*.v') if '_SEQ_' not in p.name};models['sanitized_SEQ']=pathlib.Path('asap7_SEQ_for_icarus.v').read_text()
proof=[];out=['// Functional aliases derived after matching pinned RVT/LVT Liberty logic contracts.','`timescale 1ns/10ps']
for l in types:
 r=l[:-1]+'R';entries={}
 for vt,n in [('R',r),('L',l)]:
  q=[(p,block(t,n)) for p,t in libs[vt] if re.search(r'\bcell\s*\(\s*'+re.escape(n)+r'\s*\)',t)];assert len(q)==1;entries[vt]=q[0]
 rc=contract(entries['R'][1]);lc=contract(entries['L'][1]);assert rc==lc and rc
 assert lef(Rlef,r)==lef(Llef,l)
 matches=[(name,re.search(r'\bmodule\s+'+re.escape(r)+r'\b.*?\bendmodule\b',v,re.S)) for name,v in models.items()];matches=[x for x in matches if x[1]];assert len(matches)==1
 file,m=matches[0];out.append(m.group(0).replace(r,l));proof.append(dict(rvt=r,lvt=l,logic_contract=rc,signal_lef_same_except_threshold_implant=True,source_model=file,liberty_sha256={vt:hashlib.sha256(p.read_bytes()).hexdigest()for vt,(p,_) in entries.items()}))
(D/'LVT_functional_aliases.v').write_text('\n\n'.join(out)+'\n');(D/'lvt_contract.json').write_text(json.dumps(proof,indent=2));print('PASS',len(proof),'Liberty logic and LEF same except threshold implant')
