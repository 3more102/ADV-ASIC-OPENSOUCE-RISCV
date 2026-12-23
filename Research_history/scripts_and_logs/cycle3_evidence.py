from pathlib import Path
import json,hashlib
from audit_fpga import audit
p=Path('.')
def sha(q):return hashlib.sha256(q.read_bytes()).hexdigest()
def capture(q):return {"sha256":sha(q),"text":q.read_text(errors="replace")}
variants={}
for v in ['splitmem','ungated','shiftpipe','unified_shift','unified_nowide']:
 d=Path(v); routes={}
 for p in sorted(d.glob('tune*'))+sorted(d.glob('strict*')):
  if not p.is_dir() or not (p/'run.log').exists():continue
  a={}
  if (p/'audit.json').exists(): a=json.loads((p/'audit.json').read_text())
  j=json.loads((p/'report.json').read_text()) if (p/'report.json').exists() else {}
  routes[p.name]={'hashes':{q.name:sha(q) for q in p.iterdir() if q.is_file()},'audit':a,'critical_paths':j.get('critical_paths'),'fmax':j.get('fmax'),'utilization':j.get('utilization'),'native_status':(p/'native_status').read_text().strip() if (p/'native_status').exists() else None,'report_tail':(p/'run.log').read_text()[-7000:]}
 sources={q.name:capture(q) for q in [Path('core_'+('unified_shift' if v=='unified_nowide' else v)+'.v'),Path('map_'+v+'.sh'),Path('synth_'+v+'.sh')] if q.exists()}
 for q in d.rglob('*.v'):
  if q.name in ('tb.v','shift_contract.v','shift_mutant.v'):sources[str(q)]=capture(q)
 logs={str(q):capture(q) for q in d.rglob('*.log') if q.name!='run.log' and q.name not in ('wrapped_synth.log','asic_synth.log') and q.stat().st_size<150000}
 refs={q.name:sha(q) for q in d.iterdir() if q.is_file() and q.suffix in ('.v','.odb','.spef','.drc','.rpt','.json','.csv','.tcl')}
 variants[v]={'sources':sources,'logs':logs,'native_artifact_hashes':refs,'routes':routes}
common={n:capture(Path(n)) for n in ['flow.sdc','fpga.sdc','fixed.xdc','fpga_top.v','fpga_tune.sh','audit_fpga.py','make_split_variant.py','make_shiftpipe.py','finish_saved_global.tcl','timing_check.tcl','lazy_tb.v','negative_tb.v','program_tb.v','mapped_tb.v','fpga_tb.v']}
Path('RISC_V_Independent_Cycle03_Evidence.json').write_text(json.dumps({'scope':'independent educational RV32I; FPGA internal setup; ASIC single TT; not foundry or board validation','variants':variants,'common_sources':common,'workload_hashes':{n:sha(Path(n)) for n in ['vectors.hex','program.hex']}},indent=2))
