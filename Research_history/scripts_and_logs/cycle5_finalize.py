from pathlib import Path
import json,re,hashlib
p=Path('splitmem/timing700'); a=json.loads((p/'accepted_physical.json').read_text())
assert a['accepted'] and a['drc']==0 and a['electrical']==0 and a['unloaded_proven']
rows=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',(p/'electrical_eco.freq_fine.log').read_text())]
r=max(x for x in rows if min(x[1:3])>=0 and x[3]==0);assert r[0]==692
assert 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in (p/'electrical_eco.final_electrical_692.log').read_text()
a.update(peak=int(r[0]),setup=r[1],hold=r[2],rows=sorted({tuple(x) for x in a['rows']+rows}),name='SplitMem timing 700 ECO',cap_margin=1.391567)
(p/'accepted_fine.json').write_text(json.dumps(a,indent=2))
j={'asic':a,'fpga':{},'cla_asic_global':{},'artifacts':{}}
for name,q in [('lean_write_nowide',Path('lean_write_nowide')),('lean_cla',Path('/tmp/riscv-cla/lean_cla'))]:
 routes=[]
 for t in sorted(q.glob('tune*')):
  d=json.loads((t/'audit.json').read_text());assert d['timing_complete_internal'];routes.append(d)
 assert len(routes)==3
 tests={n:(q/n).read_text() for n in ['wrapper_mapped_test.log']}
 if name=='lean_cla':tests.update({n:(q/n).read_text() for n in ['lazy_tb.log','program_tb.log','negative_tb.log']})
 assert all(x.startswith('PASS') for x in tests.values())
 j['fpga'][name]={'routes':routes,'tests':tests,'source':Path('core_lean_write.v' if name=='lean_write_nowide' else 'core_lean_cla.v').read_text()}
c=Path('/tmp/riscv-cla/cla')
j['cla_asic_global']={'source':Path('core_splitcla.v').read_text(),'sat':(c/'sat.log').read_text(),'tests':{n:(c/n).read_text() for n in ['lazy_tb.log','program_tb.log','negative_tb.log']},'freq':(c/'joint.global.freq.log').read_text(),'pin_hash':hashlib.sha256((c/'pins.tcl').read_bytes()).hexdigest()}
assert 'SAT proof finished - no model found: SUCCESS!' in j['cla_asic_global']['sat']
assert j['cla_asic_global']['pin_hash']==hashlib.sha256(Path('splitmem/pins.tcl').read_bytes()).hexdigest()
for f in [p/'optimize.tcl',p/'optimize.log',p/'electrical_eco.audit.log',p/'electrical_eco.freq.log',p/'electrical_eco.freq_fine.log',p/'electrical_eco.final_electrical_692.log',p/'electrical_eco.constants.log',p/'electrical_eco.function.log',p/'electrical_eco.unloaded.txt',p/'electrical_eco.drc',Path('flow.sdc'),Path('fixed.xdc'),Path('validate_timing700.sh'),Path('splitcla_proof.v'),Path('map_lean_write_nowide.sh')]:
 j['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'text':f.read_text()}
for f in (p/'electrical_eco.odb',p/'electrical_eco.spef',p/'electrical_eco.v',p/'electrical_eco_layout.csv'):
 j['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'bytes':f.stat().st_size}
# Persistent native failure evidence and audit coverage; no need for duplicate temp geometry.
for q in [c,Path('/tmp/riscv-cla/lean_cla')]:
 for f in q.glob('*.log'):
  if f.stat().st_size<500000: j['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'text':f.read_text()}
 for f in q.glob('tune*/report.json'):
  j['artifacts'][str(f)]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'report':json.loads(f.read_text())}
Path('RISC_V_Independent_Cycle05_Evidence.json').write_text(json.dumps(j,indent=2))
print(a['peak'],a['setup'],a['hold'],a['area'],{v:[r['mhz'] for r in x['routes']] for v,x in j['fpga'].items()})
