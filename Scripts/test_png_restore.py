import tempfile,unittest,struct,zlib,json,base64,subprocess,hashlib
from pathlib import Path
from restore_png_evidence import restore_png_records,SIGN
def sha(b):return hashlib.sha256(b).hexdigest()
def chunk(t,a):return struct.pack('>I',len(a))+t+a+struct.pack('>I',zlib.crc32(t+a))
def make(raw):
 c=zlib.compressobj(6,zlib.DEFLATED,15,8,zlib.Z_FILTERED);d=c.compress(raw)+c.flush()
 a=chunk(b'IHDR',struct.pack('>IIBBBBB',4,1,8,0,0,0,0));b=chunk(b'IEND',b'')
 return SIGN+a+chunk(b'IDAT',d)+b,{'recipe':'zlib level6 DEFLATED wbits15 memLevel8 Z_FILTERED','chunks':[{'bytes':base64.b64encode(a).decode()},{'idat':len(d)},{'bytes':base64.b64encode(b).decode()}]}
class PNGCase(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.root=Path(self.tmp.name)
  s=b'\x00\x10\x20\x30\x40';t=b'\x00\x10\x20\x30\x41'
  a,_=make(s);self.b,m=make(t);r=self.root
  for name,data in [('source.png',a),('source.raw',s),('target.raw',t),('meta.json',json.dumps(m).encode())]:(r/name).write_bytes(data)
  subprocess.run(['zstd','-q','--patch-from='+str(r/'source.raw'),str(r/'target.raw'),'-o',str(r/'patch.zst')],check=True)
  self.row=dict(source='source.png',source_sha256=sha(a),source_raw_sha256=sha(s),patch='patch.zst',patch_sha256=sha((r/'patch.zst').read_bytes()),template='meta.json',template_sha256=sha((r/'meta.json').read_bytes()),target_raw_sha256=sha(t),target_raw_size=len(t),destination='result.png',sha256=sha(self.b),size_bytes=len(self.b))
 def tearDown(self):self.tmp.cleanup()
 def test_exact_and_existing(self):
  restore_png_records(self.root,[self.row])
  self.assertEqual((self.root/'result.png').read_bytes(),self.b);restore_png_records(self.root,[self.row])
 def test_corrupt_patch(self):
  (self.root/'patch.zst').write_bytes(b'bad')
  with self.assertRaises(ValueError):restore_png_records(self.root,[self.row])
 def test_wrong_expected_bytes(self):
  self.row['sha256']='0'*64
  with self.assertRaises(ValueError):restore_png_records(self.root,[self.row])
  self.assertFalse((self.root/'result.png').exists())
 def test_conflicting_dest(self):
  (self.root/'result.png').write_bytes(b'bad')
  with self.assertRaises(ValueError):restore_png_records(self.root,[self.row])
 def test_path_escape(self):
  self.row['destination']='../escaped.png'
  with self.assertRaises(ValueError):restore_png_records(self.root,[self.row])
if __name__=='__main__':unittest.main()
