"""Exercise actual restore helper on exact reference-dictionary fixtures."""
import hashlib,json,os,shutil,subprocess,sys,tempfile,unittest
from pathlib import Path

HELPER=Path(__file__).with_name('restore_duplicate_evidence.py')
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()

@unittest.skipUnless(shutil.which('zstd'),'zstd CLI required to generate test patch')
class DeltaRestore(unittest.TestCase):
    def setUp(self):
        self.temp=tempfile.TemporaryDirectory()
        self.p=Path(self.temp.name)
        (self.p/'Scripts').mkdir()
        self.helper=self.p/'Scripts'/HELPER.name
        shutil.copy2(HELPER,self.helper)
        self.base=self.p/'base.raw';self.wanted=self.p/'wanted.raw';self.patch=self.p/'patch.zst'
        self.dest=self.p/'restored.raw'
        self.base.write_bytes((b'0123456789ABCD'*1000)+b'TAIL')
        self.wanted.write_bytes(self.base.read_bytes()[:7031]+b'NEW-DATA'+self.base.read_bytes()[7040:])
        subprocess.run(['zstd','-q','--patch-from='+str(self.base),str(self.wanted),'-o',str(self.patch)],check=True)
        self.row={'source':'base.raw','source_sha256':sha(self.base),'patch':'patch.zst','patch_sha256':sha(self.patch),'destination':'restored.raw','sha256':sha(self.wanted),'size_bytes':self.wanted.stat().st_size}
        self.write_manifest()
    def tearDown(self):self.temp.cleanup()
    def write_manifest(self):
        (self.p/'DUPLICATE_EVIDENCE.json').write_text(json.dumps({'history_payloads':[],'exact_duplicates':[],'spef_date_replacements':[],'delta_restorations':[self.row]}))
    def restore(self,env=None):
        return subprocess.run([sys.executable,str(self.helper)],capture_output=True,env=env)
    def test_cli_roundtrip_and_idempotent(self):
        for _ in range(2):
            self.assertEqual(self.restore().returncode,0)
            self.assertEqual(self.dest.read_bytes(),self.wanted.read_bytes())
    def test_python_fallback(self):
        try:import zstandard
        except ImportError:self.skipTest('optional Python fallback not installed')
        env=dict(os.environ,PATH='/nonexistent')
        self.assertEqual(self.restore(env).returncode,0)
        self.assertEqual(self.dest.read_bytes(),self.wanted.read_bytes())
    def test_damaged_patch_and_base(self):
        data=self.patch.read_bytes();self.patch.write_bytes(data+b'x')
        self.assertNotEqual(self.restore().returncode,0);self.assertFalse(self.dest.exists())
        self.patch.write_bytes(data);self.base.write_bytes(b'bad')
        self.assertNotEqual(self.restore().returncode,0);self.assertFalse(self.dest.exists())
    def test_conflict_and_path_traversal(self):
        self.dest.write_bytes(b'conflicting');self.assertNotEqual(self.restore().returncode,0)
        self.assertEqual(self.dest.read_bytes(),b'conflicting')
        self.dest.unlink();self.row['destination']='../escape.raw';self.write_manifest()
        self.assertNotEqual(self.restore().returncode,0);self.assertFalse(self.dest.exists())

if __name__=='__main__':unittest.main()
