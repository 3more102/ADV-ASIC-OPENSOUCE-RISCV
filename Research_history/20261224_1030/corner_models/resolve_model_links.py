import hashlib,json,subprocess
from pathlib import Path
root=Path('models');m=json.loads(Path('model_sources_verified.json').read_text());directory={x['name']:x for x in json.loads(Path('source_directory.json').read_text())}
out=[]
for r in m['files']:
 p=root/r['corner']/r['name']
 if p.suffix!='.gz' or p.read_bytes()[:2]==b'\x1f\x8b':continue
 name=p.read_text().strip()
 assert '/' not in name and name in directory
 d=directory[name];links=Path('source_links');links.mkdir(exist_ok=True)
 pointer=links/p.name
 if not pointer.exists():p.replace(pointer)
 target=links/name
 if not target.exists():subprocess.run(['curl','-fsSL','--max-time','120',d['download_url'],'-o',str(target)],check=True)
 b=target.read_bytes();assert len(b)==d['size'] and hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()==d['sha'] and b[:2]==b'\x1f\x8b'
 p.symlink_to(Path('../..')/target)
 out.append({'pointer':r,'target':{'name':name,'url':d['download_url'],'git_sha':d['sha'],'sha256':hashlib.sha256(b).hexdigest(),'size':len(b)}})
Path('resolved_links.json').write_text(json.dumps(out,indent=2)+'\n')
print('PASS exact upstream library symlink resolution',len(out))
