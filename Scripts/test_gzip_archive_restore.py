"""Test bit-exact native gzip archive reconstruction against actual GNU gzip."""
import hashlib,json,shutil,subprocess,sys,tempfile,unittest
from pathlib import Path
HELPER=Path(__file__).with_name('restore_duplicate_evidence.py')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
@unittest.skipUnless(shutil.which('zstd') and shutil.which('gzip'),'GNU gzip and zstd required')
class GzipRestore(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory();self.p=Path(self.temp.name)
        (self.p/'Scripts').mkdir();self.helper=self.p/'Scripts'/HELPER.name;shutil.copy2(HELPER,self.helper)
        base=self.p/'base.tar';target=self.p/'target.tar';self.src=self.p/'base.tar.gz';self.want=self.p/'wanted.tar.gz';self.patch=self.p/'target.tar.zst';self.dest=self.p/'restore.tar.gz'
        base.write_bytes(b'abcde'*10000+b'tail');target.write_bytes(base.read_bytes()[:5000]+b'changed'+base.read_bytes()[5010:])
        for a,b in [(base,self.src),(target,self.want)]:
            with b.open('wb') as f:subprocess.run(['gzip','-n','-6','-c',str(a)],stdout=f,check=True)
        subprocess.run(['zstd','-q','--patch-from='+str(base),str(target),'-o',str(self.patch)],check=True)
        self.row={'source':self.src.name,'source_sha256':sha(self.src),'patch':self.patch.name,'patch_sha256':sha(self.patch),'base_tar_sha256':sha(base),'target_tar_sha256':sha(target),'target_tar_size':target.stat().st_size,'destination':self.dest.name,'sha256':sha(self.want),'size_bytes':self.want.stat().st_size}
        self.write_manifest()
    def tearDown(self):self.temp.cleanup()
    def write_manifest(self):
        (self.p/'DUPLICATE_EVIDENCE.json').write_text(json.dumps({'history_payloads':[],'exact_duplicates':[],'spef_date_replacements':[],'delta_restorations':[],'gzip_archive_restorations':[self.row]}))
    def run_helper(self):return subprocess.run([sys.executable,str(self.helper)],capture_output=True)
    def test_exact_and_idempotent(self):
        for i in range(2):
            self.assertEqual(self.run_helper().returncode,0)
            self.assertEqual(self.dest.read_bytes(),self.want.read_bytes())
    def test_damaged_patch_and_base(self):
        buf=self.patch.read_bytes();self.patch.write_bytes(buf+b'x')
        self.assertNotEqual(self.run_helper().returncode,0);self.assertFalse(self.dest.exists())
        self.patch.write_bytes(buf);self.src.write_bytes(b'wrong')
        self.assertNotEqual(self.run_helper().returncode,0);self.assertFalse(self.dest.exists())
    def test_wrong_tar_digest_and_output_digest(self):
        old=self.row['target_tar_sha256'];self.row['target_tar_sha256']='0'*64;self.write_manifest()
        self.assertNotEqual(self.run_helper().returncode,0);self.assertFalse(self.dest.exists())
        self.row['target_tar_sha256']=old;self.row['sha256']='0'*64;self.write_manifest()
        self.assertNotEqual(self.run_helper().returncode,0);self.assertFalse(self.dest.exists())
if __name__=='__main__':unittest.main()
