import json,glob,pathlib,re,hashlib,subprocess,datetime
P=pathlib.Path
def sha(p):
 h=hashlib.sha256()
 with P(p).open('rb') as f:
  for b in iter(lambda:f.read(1<<20),b''): h.update(b)
 return h.hexdigest()
def tx(p):return P(p).read_text(errors='replace') if P(p).is_file() else ''
summary=json.load(open('summary.json'))
s={'scope':'Independent educational RV32I integer subset; not the assigned core','created_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'summary':summary,'source_sha256':{},'fpga_runs':{},'asic_runs':{},'tools':{}}
for p in list(P('.').glob('*.v'))+list(P('.').glob('*.py'))+list(P('.').glob('*.tcl'))+list(P('.').glob('*.sdc'))+list(P('.').glob('*.xdc'))+list(P('.').glob('*.hex')):
 if p.name not in ['RISC_V_Independent_Timing_Evidence.json']: s['source_sha256'][p.name]=sha(p)
for v in summary['variants']:
 p=P(v)
 for folder in p.iterdir():
  if not folder.is_dir() or not (folder/'report.json').exists():continue
  try:d=json.load((folder/'report.json').open())
  except:continue
  l=tx(folder/'run.log')
  s['fpga_runs'][str(folder)]={'report_sha256':sha(folder/'report.json'),'fmax':d.get('fmax'),'critical_paths':d.get('critical_paths'),'utilization':d.get('utilization'),
  'audit':json.loads(tx(folder/'audit.json')) if (folder/'audit.json').exists() else None,'native_exit_status':tx(folder/'native_status').strip() or None,
  'native_log_sha256':sha(folder/'run.log'),'native_log_tail':l[-18000:],
  'routed_json_sha256':sha(folder/'routed.json') if (folder/'routed.json').exists() else None,'fasm_sha256':sha(folder/'routed.fasm') if (folder/'routed.fasm').exists() else None}
 a={}
 for f in p.iterdir():
  if f.is_file() and f.suffix in ('.log','.rpt','.json','.odb','.spef','.v'):
   if f.name in ('wrapped.json','fpga.json'):continue
   if f.suffix in ('.log','.rpt') and ('synth' not in f.name and 'compile' not in f.name):
    a[f.name]={'sha256':sha(f),'tail':tx(f)[-20000:]}
   else:a[f.name]={'sha256':sha(f)}
 s['asic_runs'][v]=a
Y=P('../riscv-sequential-gate/fpga/oss-cad-suite/bin/yosys').resolve();O=P('../riscv-sequential-gate/physical/openroad.sh').resolve();F=P('../riscv-sequential-gate/fpga/xc7/bin/nextpnr-xilinx').resolve()
for k,exe,args in [('yosys',Y,['-V']),('openroad',O,['-version']),('nextpnr',F,['--version'])]:
 try:s['tools'][k]={'version':subprocess.check_output([str(exe),*args],stderr=subprocess.STDOUT,text=True).strip(),'launcher_sha256':sha(exe)}
 except:pass
for k,p in [('liberty','../riscv-sequential-gate/physical/platform/lib/NangateOpenCellLibrary_typical.lib'),('xc7_database','../riscv-sequential-gate/fpga/openxc7.tgz'),('oss_cad_suite','../riscv-sequential-gate/fpga/oss.tgz')]:s['tools'][k]={'sha256':sha(p)}
P('RISC_V_Independent_Timing_Evidence.json').write_text(json.dumps(s,separators=(',',':')))
print(P('RISC_V_Independent_Timing_Evidence.json').stat().st_size)
