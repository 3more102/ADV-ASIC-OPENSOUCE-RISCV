#!/usr/bin/env python3
"""Exactly reconstruct native screenshot PNG bytes, not a visual substitute."""
import base64,hashlib,json,struct,subprocess,tempfile,zlib
from pathlib import Path
SIGN=b'\x89PNG\r\n\x1a\n'
def digest(b):return hashlib.sha256(b).hexdigest()
def checked(root,name,expected):
 p=(root/name).resolve()
 if not p.is_relative_to(root.resolve()):raise ValueError('unsafe path '+name)
 b=p.read_bytes()
 if digest(b)!=expected:raise ValueError('hash mismatch '+name)
 return b
def decode(b):
 if b[:8]!=SIGN:raise ValueError('invalid PNG signature')
 i=8;parts=[]
 while i<len(b):
  if i+12>len(b):raise ValueError('truncated PNG chunk')
  n=struct.unpack('>I',b[i:i+4])[0];t=b[i+4:i+8]
  if i+12+n>len(b):raise ValueError('truncated PNG data')
  a=b[i+8:i+8+n]
  if struct.unpack('>I',b[i+8+n:i+12+n])[0]!=zlib.crc32(t+a):raise ValueError('PNG CRC')
  if t==b'IDAT':parts.append(a)
  i+=12+n
 if not parts:raise ValueError('missing image data')
 return zlib.decompress(b''.join(parts))
def encode(raw,meta):
 if meta['recipe']!='zlib level6 DEFLATED wbits15 memLevel8 Z_FILTERED':raise ValueError('unsupported recipe')
 c=zlib.compressobj(6,zlib.DEFLATED,15,8,zlib.Z_FILTERED)
 zz=c.compress(raw)+c.flush();i=0;out=bytearray(SIGN)
 for v in meta['chunks']:
  if set(v)=={'bytes'}:
   b=base64.b64decode(v['bytes'],validate=True)
   if len(b)<12 or len(b)!=struct.unpack('>I',b[:4])[0]+12 or b[4:8]==b'IDAT' or zlib.crc32(b[4:-4])!=struct.unpack('>I',b[-4:])[0]:raise ValueError('invalid chunk template')
   out.extend(b)
  elif set(v)=={'idat'}:
   n=v['idat']
   if type(n) is not int or n<0 or i+n>len(zz):raise ValueError('invalid IDAT slice')
   a=zz[i:i+n];i+=n;t=b'IDAT'+a
   out.extend(struct.pack('>I',n)+t+struct.pack('>I',zlib.crc32(t)))
  else:raise ValueError('invalid template')
 if i!=len(zz):raise ValueError('recipe bytes mismatch')
 return bytes(out)
def restore_png_records(root,rows):
 root=Path(root).resolve()
 for row in rows:
  dest=(root/row['destination']).resolve()
  if not dest.is_relative_to(root):raise ValueError('unsafe destination')
  b=checked(root,row['source'],row['source_sha256']);raw=decode(b)
  if digest(raw)!=row['source_raw_sha256']:raise ValueError('reference filtered stream mismatch')
  patch=checked(root,row['patch'],row['patch_sha256']);meta=json.loads(checked(root,row['template'],row['template_sha256']))
  if dest.exists():
   current=dest.read_bytes()
   if len(current)!=row['size_bytes'] or digest(current)!=row['sha256']:raise ValueError('conflicting destination')
   continue
  with tempfile.TemporaryDirectory(prefix='riscv_png_restore_') as td:
   t=Path(td);(t/'reference').write_bytes(raw);(t/'patch').write_bytes(patch)
   with (t/'target').open('wb') as f:subprocess.run(['zstd','-q','-d','--stdout','--patch-from='+str(t/'reference'),str(t/'patch')],stdout=f,check=True)
   data=(t/'target').read_bytes()
   if len(data)!=row['target_raw_size'] or digest(data)!=row['target_raw_sha256']:raise ValueError('filtered stream hash mismatch')
   result=encode(data,meta)
   if len(result)!=row['size_bytes'] or digest(result)!=row['sha256']:raise ValueError('original screenshot not reproduced exactly')
   dest.parent.mkdir(parents=True,exist_ok=True);tmp=dest.with_name(dest.name+'.restore_tmp')
   try:tmp.write_bytes(result);tmp.replace(dest)
   finally:tmp.unlink(missing_ok=True)
 print(f'PASS {len(rows)} exact PNG evidence reconstruction(s).')
