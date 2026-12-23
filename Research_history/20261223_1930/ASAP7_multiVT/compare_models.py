from pathlib import Path
import gzip,re,json
D=Path('/tmp/asap7_multiVT/platform/lib/NLDM')
p=re.compile(r'^  cell\s*\(([^)\n]*)\)\s*\{\n.*?^  \}',re.M|re.S)
def cells(vt):
 out={}
 for f in D.glob(f'*_{vt}_TT_*'):
  s=gzip.open(f,'rt').read() if f.suffix=='.gz' else f.read_text()
  for m in p.finditer(s):
   name=m.group(1);body=m.group(0)
   norm=re.sub(r'_(R|L|SL)$','',name)
   # Every pin's name and function, plus sequential state equations and polarity.
   pins=re.findall(r'^\s*pin\s*\(([^)]*)\)\s*\{',body,re.M)
   ff=re.findall(r'^\s*(?:ff|latch)\s*\(([^)]*)\)\s*\{(.*?)^\s*\}',body,re.M|re.S)
   attrs=re.findall(r'^\s*(function|next_state|clocked_on|clear|preset|clear_preset_var[12]|direction|three_state)\s*:\s*([^;]*);',body,re.M)
   out[norm]={'pins':pins,'attrs':[(k,re.sub(r'\s+','',v)) for k,v in attrs], 'ff':[(k,re.sub(r'\s+','',v)) for k,v in ff]}
 return out
r=cells('RVT')
for vt in ('LVT','SLVT'):
 a=cells(vt);print(vt,'masters',len(a),'baseline',len(r))
 assert set(a)==set(r)
 diff=[k for k in r if r[k]!=a[k]]
 print(vt,'logical signature differences',diff)
 if diff:
  for k in diff[:3]:print(k,r[k],a[k])
 assert not diff
print('PASS all cell pins, Boolean function and sequential state signatures match')
