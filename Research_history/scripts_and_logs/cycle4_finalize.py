from pathlib import Path
import json,re,hashlib
p=Path('splitmem/timing660')
a=json.loads((p/'accepted_physical.json').read_text())
assert a['accepted'] and a['drc']==0 and a['electrical']==0 and a['unloaded_proven']
s=(p/'electrical_eco.freq_fine.log').read_text(); rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',s)]
r=max(x for x in rows if min(x[1:3])>=0 and x[3]==0); assert r[0]==666
assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in (p/'electrical_eco.final_electrical_666.log').read_text()
a.update(peak=int(r[0]),setup=r[1],hold=r[2],rows=sorted({tuple(x) for x in a['rows']+rows}),name='SplitMem timing-driven ECO',cap_margin=1.391567)
(p/'accepted_fine.json').write_text(json.dumps(a,indent=2))
result={'asic':a,'fpga':{},'artifacts':{}}
for v in ('lean_unified','lean_write'):
 q=Path(v); rr=[]
 for t in sorted(q.glob('tune*')):
  if not (t/'audit.json').exists():continue
  j=json.loads((t/'audit.json').read_text());assert j['timing_complete_internal'];rr.append(j)
 assert len(rr)==3
 result['fpga'][v]={'routes':rr,'tests':{n:(q/n).read_text() for n in ['lazy_tb.log','program_tb.log','negative_tb.log','wrapper_mapped_test.log','miter/test.log']},'source':Path(f'core_{v}.v').read_text()}
 for n in result['fpga'][v]['tests'].values():assert n.startswith('PASS')
for f in [p/'optimize.tcl',p/'optimize.log',p/'electrical_eco.audit.log',p/'electrical_eco.freq.log',p/'electrical_eco.freq_fine.log',p/'electrical_eco.final_electrical_666.log',p/'electrical_eco.constants.log',p/'electrical_eco.function.log',p/'electrical_eco.unloaded.txt',p/'electrical_eco.drc',Path('flow.sdc'),Path('fixed.xdc'),Path('validate_timing660.sh'),Path('cycle4_finalize.py')]:
 result['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'text':f.read_text()}
for f in (p/'electrical_eco.odb',p/'electrical_eco.spef',p/'electrical_eco.v',p/'electrical_eco_layout.csv'):
 result['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'bytes':f.stat().st_size}
Path('RISC_V_Independent_Cycle04_Evidence.json').write_text(json.dumps(result,indent=2))
print(a['peak'],a['setup'],a['hold'],a['area'],{v:[r['mhz'] for r in x['routes']] for v,x in result['fpga'].items()})
