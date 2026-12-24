import zlib,struct,hashlib,json,base64,subprocess,tempfile,zipfile
from pathlib import Path
P=Path('<ARCHIVE_ROOT>');W=Path('<RUN_DIR>/png_compact')
D=json.loads((P/'DUPLICATE_EVIDENCE.json').read_text());srcs={r['source'] for k in ('exact_duplicates','delta_restorations','spef_date_replacements','gzip_archive_restorations') for r in D[k]}
def sha(b):return hashlib.sha256(b).hexdigest()
def decode(b):
 assert b[:8]==b'\x89PNG\r\n\x1a\n';i=8;chunks=[];ids=[]
 while i<len(b):
  n=struct.unpack('>I',b[i:i+4])[0];t=b[i+4:i+8];a=b[i+8:i+8+n]
  assert struct.unpack('>I',b[i+n+8:i+n+12])[0]==zlib.crc32(t+a)
  if t==b'IDAT':ids.append(a);chunks.append({'idat':n})
  else:chunks.append({'bytes':base64.b64encode(b[i:i+12+n]).decode()})
  i+=n+12
 assert i==len(b)
 return zlib.decompress(b''.join(ids)),b''.join(ids),chunks
def recomp(raw):
 c=zlib.compressobj(6,zlib.DEFLATED,15,8,zlib.Z_FILTERED);return c.compress(raw)+c.flush()
def assemble(raw,template):
 zz=recomp(raw);i=0;b=b'\x89PNG\r\n\x1a\n'
 for v in template:
  if 'bytes' in v:b+=base64.b64decode(v['bytes'])
  else:
   n=v['idat'];a=zz[i:i+n];assert len(a)==n;i+=n;t=b'IDAT'+a;b+=struct.pack('>I',n)+t+struct.pack('>I',zlib.crc32(t))
 assert i==len(zz)
 return b
sources=[
 'ASIC/asap7_leaf_rebalance_2532/asap7_native_route.png',
 'ASIC/asap7_leaf_rebalance_2532/asap7_native_detail.png',
 'ASIC/asap7_route_preserving_2195/asap7_native_route.png',
 'ASIC/asap7_mixed_2116/asap7_native_route.png',
 'ASIC/asap7_pilot_1979/asap7_native_route.png',
 'ASIC/asap7_pilot_1979/asap7_native_detail.png',
 'ASIC/nangate45_filled_2011/openroad_native_route.png',
 'ASIC/nangate45_filled_2011/openroad_native_detail.png',
 'ASIC/native/native_timing_cone.png',
]
base=[]
for i,n in enumerate(sources):
 p=P/n
 if p.exists():
  raw,_,_=decode(p.read_bytes());base.append((n,raw,W/f'base{i}.raw'));base[-1][2].write_bytes(raw)
rows=[]
with zipfile.ZipFile('<RUN_DIR>/readback/Omar_Islam_RISCV_ASIC_FPGA_All_Data.zip') as z:
 for a in sorted(z.infolist(),key=lambda r:r.compress_size,reverse=True):
  n=a.filename.removeprefix('RISCV_DATA_PACKAGE/')
  if not n.endswith('.png') or a.compress_size<500000 or n in srcs:continue
  p=P/n;b=p.read_bytes();raw,ids,template=decode(b)
  if recomp(raw)!=ids:print('NOT EXACT REENCODE',n,flush=True);continue
  assert assemble(raw,template)==b
  target=W/'target.raw';target.write_bytes(raw);best=None
  for src,rb,srcraw in base:
   if len(rb)!=len(raw) or src==n:continue
   patch=W/'probe.zst';subprocess.run(['zstd','-q','-f','-9','--patch-from='+str(srcraw),str(target),'-o',str(patch)],check=True)
   size=patch.stat().st_size
   if best is None or size<best[0]:best=(size,src,rb,patch.read_bytes())
  if best:
   size,src,rb,patch=best
   meta=json.dumps({'chunks':template,'recipe':'zlib level6 DEFLATED wbits15 memLevel8 Z_FILTERED','zlib_runtime':zlib.ZLIB_RUNTIME_VERSION},separators=(',',':')).encode()
   saving=a.compress_size-(size+len(meta));print(n,'saving',saving,'from',src,flush=True)
   if saving>150000:
    stem=sha(b);pfile=W/(stem+'.pngraw.zst');pfile.write_bytes(patch);mfile=W/(stem+'.pngtemplate.json');mfile.write_bytes(meta)
    ref=W/'ref.raw';ref.write_bytes(rb);got=subprocess.check_output(['zstd','-q','-d','--stdout','--patch-from='+str(ref),str(pfile)])
    assert got==raw and assemble(got,template)==b
    rows.append({'source':src,'source_sha256':sha((P/src).read_bytes()),'source_raw_sha256':sha(rb),'patch_file':str(pfile),'patch_sha256':sha(patch),'template_file':str(mfile),'template_sha256':sha(meta),'target_raw_sha256':sha(raw),'target_raw_size':len(raw),'destination':n,'sha256':sha(b),'size_bytes':len(b),'saved_estimate':saving})
(W/'compaction.json').write_text(json.dumps(rows,indent=2)+'\n')
for x in W.glob('*.raw'):x.unlink()
(W/'probe.zst').unlink(missing_ok=True)
print('TOTAL',len(rows),sum(r['saved_estimate'] for r in rows),flush=True)
