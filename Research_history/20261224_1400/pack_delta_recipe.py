import hashlib,json,tarfile,zipfile,subprocess,shutil,tempfile
from pathlib import Path
P=Path('<ARCHIVE_ROOT>');W=Path('<RUN_DIR>')
OLD=W/'readback/Omar_Islam_RISCV_ASIC_FPGA_All_Data.zip';OUT=W/'deliver/Omar_Islam_RISCV_ASIC_FPGA_All_Data.zip';OUT.parent.mkdir(exist_ok=True)
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for b in iter(lambda:f.read(1<<20),b''):h.update(b)
 return h.hexdigest()
mfile=P/'DUPLICATE_EVIDENCE.json';doc=json.loads(mfile.read_text());old={l.split('  ./',1)[1]:l.split('  ./',1)[0] for l in (P/'SHA256SUMS').read_text().splitlines()}
cfg=json.loads((W/'newconfig.json').read_text());nroots=['Research_history/20261224_1400/']+cfg.get('newroots',[])
paths=[str(p.relative_to(P)) for q in nroots for p in (P/q).rglob('*') if p.is_file() and not p.is_symlink() and '__pycache__' not in p.parts]
paths.sort(key=lambda n:(0 if n.startswith('ASIC/') else 1 if n.startswith('Verification/') else 2,n))
direct=cfg.get('direct',[]).copy();late={e['destination'] for k in ('delta_restorations','spef_date_replacements','gzip_archive_restorations') for e in doc.get(k,[])};png_dest={r['destination'] for r in doc.get('png_filter_restorations',[])}
src_by_hash={h:n for n,h in old.items() if n not in late and n not in png_dest and (P/n).is_file()}
logical=old.copy();raw=[];delta=doc.setdefault('delta_restorations',[]);n0=len(delta);d0=len(doc['exact_duplicates'])
D=P/'Research_history/20261224_1400_reference_deltas';D.mkdir(exist_ok=True)
A='ASIC/asap7_output_resize_2537/';F='FPGA/spec_capture/'
def ref(n):
 f=Path(n).name;c=[]
 if n.startswith('Verification/'):
  for u in cfg.get('newroots',[]):
   if u.startswith('ASIC/'):c.append(u.rstrip('/')+'/'+('GDS_scope/'+f if '/GDS_scope/' in n else f))
 if ('asap7_' in n or '/leaf49_65_' in n):
  c.append(A+('GDS_scope/'+f if '/GDS_scope/' in n else f))
  if f in ('hold_inserted.odb','global.odb','placed.odb','fresh.odb','changed.odb','changed_global.odb'):c.append(A+'routed.odb')
  if f in ('hold_inserted.def','placed.def','unrouted.def','fresh.def','changed_global.def'):c.append(A+'routed.def')
  if f in ('hold_inserted.v','placed.v','fresh.v','changed_global.v'):c.append(A+'routed.v')
 if 'fpga_' in n:
  if f=='anchored.json':c.insert(0,F+'wrapped.json')
  if f in ('wrapped.json','wrapped.v'):c.append(F+f)
  if f in ('routed.json','routed.fasm','routed.sdf','report.json'):c.append(F+'native196/'+f)
 return next((b for b in c if b in logical and (P/b).is_file() and b!=n and b not in png_dest),None)
for n in paths:
 p=P/n;h=sha(p);logical[n]=h
 if h in src_by_hash and (P/src_by_hash[h]).is_file():
  doc['exact_duplicates'].append({'source':src_by_hash[h],'destination':n,'sha256':h,'size_bytes':p.stat().st_size});continue
 b=ref(n)
 if b and p.stat().st_size>300000 and p.suffix!='.png':
  src=P/b;assert sha(src)==logical[b]
  dst=D/(h+'_'+logical[b][:16]+'.zst')
  if not dst.exists():subprocess.run(['zstd','-q','-9','--patch-from='+str(src),str(p),'-o',str(dst)],check=True)
  got=subprocess.check_output(['zstd','-q','-d','--stdout','--patch-from='+str(src),str(dst)])
  assert len(got)==p.stat().st_size and hashlib.sha256(got).hexdigest()==h
  rel=str(dst.relative_to(P));delta.append({'source':b,'source_sha256':logical[b],'patch':rel,'patch_sha256':sha(dst),'destination':n,'sha256':h,'size_bytes':p.stat().st_size});direct.append(rel);continue
 src_by_hash[h]=n
 if (p.stat().st_size>300000 and p.suffix not in ['.png']) or p.suffix in ['.odb','.def','.spef','.gds','.vcd','.fasm','.sdf','.guide']:raw.append(n)
 else:direct.append(n)
payload=[]
if raw:
 n='Research_history/20261224_1400_native_lossless.tar.xz'
 with tarfile.open(P/n,'w:xz',preset=7) as t:
  for m in sorted(raw,key=lambda n:(Path(n).suffix,Path(n).name,n)):t.add(P/m,arcname=m,recursive=False)
 e={'compression':'tar.xz','path':n,'sha256':sha(P/n),'members':{m:sha(P/m) for m in raw}}
 with tarfile.open(P/n,'r|xz') as t:
  for m in t:assert hashlib.sha256(t.extractfile(m).read()).hexdigest()==e['members'][m.name]
 doc['history_payloads'].append(e);payload.append(n)
mfile.write_text(json.dumps(doc,indent=2)+'\n')
changed=['README.md','DUPLICATE_EVIDENCE.json']+cfg.get('changed',[])
for m in direct+payload+changed:logical[m]=sha(P/m)
(P/'SHA256SUMS').write_text(''.join(f'{logical[m]}  ./{m}\n' for m in sorted(logical)))
changed+=['SHA256SUMS'];skip=set(changed);prefix='RISCV_DATA_PACKAGE/'
with zipfile.ZipFile(OLD) as src,zipfile.ZipFile(OUT,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6,allowZip64=True) as out:
 for i in src.infolist():
  rel=i.filename.removeprefix(prefix)
  if rel not in skip:out.writestr(i,src.read(i))
 for m in sorted(set(direct+payload+changed)):out.write(P/m,prefix+m)
print('ZIP',OUT.stat().st_size,sha(OUT),'logical',len(logical),'new raw',len(raw),'new duplicate',len(doc['exact_duplicates'])-d0,'new deltas',len(delta)-n0,flush=True)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None
 for m in set(direct+payload+changed)-{'SHA256SUMS'}:assert hashlib.sha256(z.read(prefix+m)).hexdigest()==logical[m]
print('PASS ZIP CRC/new direct, raw and reference delta hashes.',flush=True)
