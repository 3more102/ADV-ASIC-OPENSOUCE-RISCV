import hashlib,json,subprocess,concurrent.futures,sys
from pathlib import Path
d=json.loads(Path('model_sources.json').read_text());root=Path('models');root.mkdir(exist_ok=True)
def fetch(row):
 p=root/row['corner']/row['name'];p.parent.mkdir(exist_ok=True)
 if not p.exists():subprocess.run(['curl','-fsSL','--max-time','120','--retry','1',row['url'],'-o',str(p)],check=True)
 b=p.read_bytes();h=hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
 assert h==row['git_sha'] and len(b)==row['size'],p
 return {**row,'sha256':hashlib.sha256(b).hexdigest()}
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
 rows=list(ex.map(fetch,d['files']))
Path('model_sources_verified.json').write_text(json.dumps({**d,'files':rows},indent=2)+'\n')
print('PASS',len(rows),'complete source Liberty byte hashes;',sum(r['size'] for r in rows),'bytes')
