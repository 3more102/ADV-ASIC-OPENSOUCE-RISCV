"""Get exact official pinned Liberty sources, including the one git symlink.
The full model downloads are upstream dependencies, not embedded result data."""
import hashlib,json,subprocess,concurrent.futures
from pathlib import Path
here=Path(__file__).resolve().parent
m=json.loads((here/'model_sources_verified.json').read_text())
links=json.loads((here/'resolved_links.json').read_text())
root=Path('models');root.mkdir(exist_ok=True)
links_map={r['pointer']['name']:r for r in links}
def get(row,path):
 path.parent.mkdir(parents=True,exist_ok=True)
 subprocess.run(['curl','-fsSL','--retry','1','--max-time','120',row['url'],'-o',str(path)],check=True)
 b=path.read_bytes()
 assert len(b)==row['size'] and hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()==row['git_sha'] and hashlib.sha256(b).hexdigest()==row['sha256'],path
def fetch(row):
 f=root/row['corner']/row['name']
 if row['name'] in links_map:
  rec=links_map[row['name']]
  p=Path('source_links')/row['name'];get(row,p)
  target=Path('source_links')/rec['target']['name'];get(rec['target'],target)
  assert p.read_text().strip()==target.name
  f.parent.mkdir(exist_ok=True,parents=True);f.symlink_to(Path('../..')/target)
 else:get(row,f)
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:list(ex.map(fetch,m['files']))
print('PASS all pinned official sources and target of upstream symlink; see models/SS and models/FF.')
