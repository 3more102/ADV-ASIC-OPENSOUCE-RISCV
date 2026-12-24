import json,gzip,re
from pathlib import Path
d=json.loads(Path('model_sources_verified.json').read_text());fields={}
for r in d['files']:
 f=Path('models')/r['corner']/r['name']
 with (gzip.open(f,'rt') if f.suffix=='.gz' else f.open()) as b:
  header=''
  for l in b:
   if re.match(r'^\s*cell\s*\(',l):break
   header+=l
 a=re.search(r'\blibrary\s*\(\s*([^)]*)\)',header)
 v={k:re.search(r'(?m)^\s*'+k+r'\s*:\s*([^;]+)',header)[1].strip() for k in ('nom_voltage','nom_temperature','nom_process','default_operating_conditions','time_unit')}
 v['library']=a[1] if a else None;v['name']=r['name'];fields[r['name']]=v
 for k,exp in (('nom_voltage','0.77' if r['corner']=='FF' else '0.63'),('nom_temperature','0' if r['corner']=='FF' else '100')):
  assert float(v[k])==float(exp),(r['name'],k,v[k])
Path('corner_metadata.json').write_text(json.dumps(fields,indent=2)+'\n')
print('30 model headers match 0.77V 0C FF and 0.63V 100C SS.')
