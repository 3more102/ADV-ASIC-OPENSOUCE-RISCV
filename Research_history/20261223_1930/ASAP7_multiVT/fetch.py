import json,pathlib,subprocess,hashlib,concurrent.futures
root=pathlib.Path('/tmp/asap7_multiVT')
commit='4d6cab2e7afe6b3eeb96b0dc625e405772aa4a92';prefix='flow/platforms/asap7/'
tree=json.loads((root/'tree.json').read_text())['tree']
files=[x for x in tree if x['path'].startswith(prefix) and (('LVT_TT' in x['path'] and 'nldm' in x['path'] and 'FAKE' not in x['path']) or x['path'].endswith(('asap7sc7p5t_28_L_1x_220121a.lef','asap7sc7p5t_28_SL_1x_220121a.lef')))]
assert len(files)==12
(root/'download_manifest.json').write_text(json.dumps(files,indent=2))
def load(x):
 n=x['path'];p=root/'platform'/n.removeprefix(prefix);p.parent.mkdir(parents=True,exist_ok=True)
 subprocess.run(['curl','--fail','--silent','--show-error','--retry','2','--max-time','120','https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/'+commit+'/'+n,'-o',str(p)],check=True)
 b=p.read_bytes();assert len(b)==x['size'];assert hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==x['sha'];print('PASS',n,len(b),flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(load,files))
