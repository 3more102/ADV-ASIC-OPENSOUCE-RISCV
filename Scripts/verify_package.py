#!/usr/bin/env python3
"""Portable integrity check and native replay of the accepted results."""
import argparse, hashlib, json, os, pathlib, re, shutil, subprocess,tempfile
from audit_fpga import audit
R=pathlib.Path(__file__).resolve().parents[1]
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for buf in iter(lambda:f.read(1<<20),b''):h.update(buf)
 return h.hexdigest()
def manifest():
 from restore_duplicate_evidence import restore
 restore()
 p=R/'SHA256SUMS'
 rows=p.read_text().splitlines()
 for row in rows:
  expected,name=row.split('  ',1)
  assert sha(R/name)==expected,name
 print(f'PASS {len(rows)} file SHA-256 checks')
def run(cmd,cwd,log,env=None):
 with log.open('w') as f:subprocess.run([str(x) for x in cmd],cwd=cwd,env=env,stdout=f,stderr=subprocess.STDOUT,check=True)
def tool(name,default): return os.getenv(name,default)
def asic(tmp):
 a=tmp/'ASIC';d=a/'native';d.mkdir(parents=True)
 ar=R/'ASIC/native';shutil.copy(R/'ASIC/flow.sdc',a)
 for n in ['carry1000.odb','carry1000.spef','carry1000.v','carry1000.drc','final_peak.tcl','mapped_longer_tb.v']:shutil.copy(ar/n,d)
 e=json.loads((ar/'accepted_fine.json').read_text());peak=e['peak']
 env=dict(os.environ,PLATFORM=str(R/'Technology/Nangate45'),MODE='carry1000',DB='carry1000.odb')
 assert (d/'carry1000.drc').stat().st_size==0
 for n in ('carry1000.odb','carry1000.spef','carry1000.v'):assert sha(d/n)==e['sha256'][n]
 for f in (1000,peak,peak+1):
  src=(d/'final_peak.tcl').read_text().replace(f'set freq {peak}',f'set freq {f}');t=d/f'replay{f}.tcl';t.write_text(src);l=d/f'replay{f}.log'
  run([tool('OPENROAD','openroad'),'-exit',t],d,l,env)
  s=l.read_text();sl=[float(x) for x in re.findall(r'([\d.-]+)\s+slack \((?:MET|VIOLATED)\)',s)]
  rows={int(x[0]):x for x in e['rows']};assert len(sl)==2 and all(abs(sl[i]-rows[f][i+1])<1.1e-6 for i in range(2))
  if f<=peak: assert min(sl)>=0 and 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in s
  else: assert min(sl)<0
 run([tool('OPENROAD','openroad'),'-exit',R/'Scripts/timing_check.tcl'],d,d/'replay_audit.log',env)
 run([tool('OPENROAD','openroad'),'-exit',R/'Scripts/audit_constants.tcl'],d,d/'replay_constants.log',env)
 s=(d/'replay_audit.log').read_text().splitlines();i=next(i for i,x in enumerate(s)if re.search('Found [0-9]+ unannotated drivers',x));j=next(i for i,x in enumerate(s)if 'partially unannotated drivers' in x)
 u={x.strip() for x in s[i+1:j] if x.strip()};q=set((d/'carry1000.unloaded.txt').read_text().splitlines())
 assert not u-q and 'Found 0 partially unannotated drivers.' in s
 assert (d/'replay_constants.log').read_text().count('LOGIC0_X1/Z')==2
 expected=set(e.get('inactive_scan_pins',[]))
 run([tool('OPENROAD','openroad'),'-exit',R/'Scripts/audit_scan_ties.tcl'],d,d/'replay_scan_ties.log',env)
 scanlog=(d/'replay_scan_ties.log').read_text();scanpins=set(re.findall(r'^INACTIVE_SCAN_PIN (\S+) TIED_ZERO \S+/Z$',scanlog,re.M))
 assert scanpins==expected and int(re.search(r'^INACTIVE_SCAN_COUNT (\d+)$',scanlog,re.M).group(1))==len(expected)
 m=re.search(r'There are (\d+) unconstrained endpoints\.\n((?:  [^\n]+\n)+)','\n'.join(s)+'\n')
 assert m and int(m.group(1))==len(expected)+2 and {x.strip() for x in m.group(2).splitlines()}==expected|{'mem_addr[0]','mem_addr[1]'}
 print(f'PASS {len(expected)} physically tied inactive scan inputs; no unexplained unconstrained endpoints')
 if e.get('inactive_async_pins'):
  run([tool('OPENROAD','openroad'),'-exit',R/'Scripts/audit_async_ties.tcl'],d,d/'replay_async_ties.log',env)
  log=(d/'replay_async_ties.log').read_text()
  async_pins=set(re.findall(r'^INACTIVE_ASYNC_PIN (\S+) TIED_ONE \S+/Z$',log,re.M))
  assert async_pins==set(e['inactive_async_pins']) and int(re.search(r'^INACTIVE_ASYNC_COUNT (\d+)$',log,re.M).group(1))==len(async_pins)
  print(f'PASS {len(async_pins)} physically tied inactive async inputs')

 shutil.copy(R/'tests/vectors.hex',d)
 iv=[tool('IVERILOG','iverilog')]+(['-B',os.environ['IVL_BASE']] if 'IVL_BASE' in os.environ else [])
 run(iv+['-g2012','-s','tb','-Ptb.PIPE=2','-o','replay.vvp','carry1000.v',R/'Technology/Nangate45/cell_sim.v','mapped_longer_tb.v'],d,d/'compile.log')
 run([tool('VVP','vvp'),'replay.vvp'],d,d/'function.log')
 assert f'PASS PIPE=2 retired=1563 expected_signature_values=32 total_cycles={e["cycles"]}' in (d/'function.log').read_text()
 if e.get('supplemental_drc_markers')==0:
  run([tool('OPENROAD','openroad'),'-exit',R/'ASIC/native/check.tcl'],d,d/'replay_supplemental_drc.log',env)
  assert (d/'supplemental_drc.txt').stat().st_size==0
  print('PASS independent native supplemental LEF DRC, zero markers')
 print(f'PASS ASIC: {peak} MHz extracted timing, next 1 MHz fails; mapped functional replay')
def fpga(tmp):
 e=json.loads((R/'Verification/RISC_V_FPGA_19091_Evidence.json').read_text());f=R/'FPGA/native';d=tmp/'FPGA_replay_target185';d.mkdir(parents=True)
 iv=[tool('IVERILOG','iverilog')]+(['-B',os.environ['IVL_BASE']] if 'IVL_BASE' in os.environ else [])
 shutil.copy(R/'tests/vectors.hex',d)
 run(iv+['-g2012','-DMAPPED','-s','tb','-o','replay.vvp',f/'wrapped.v',R/'Technology/Xilinx/cells_sim.v',f/'fpga_tb_long.v'],d,d/'compile.log')
 run([tool('VVP','vvp'),'replay.vvp'],d,d/'function.log')
 assert (d/'function.log').read_text().startswith('PASS FPGA wrapper')
 run([tool('NEXTPNR','nextpnr-xilinx'),'--device','xc7z020clg400-1','--json',f/'wrapped.json','-o',f'xdc={R}/Constraints/fixed.xdc','--sdc',f/'router_tmg_target185/target.sdc','--freq','185','--threads','2','--seed','2','--placer-heap-timingweight','30','--placer-heap-critexp','4','--tmg-ripup','--router2-alt-weights','--router2-slack-order','--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm'],d,d/'run.log')
 a=audit(d); assert a['timing_complete_internal'] and abs(a['mhz']-e['audit']['mhz'])<1e-6
 assert sha(d/'routed.fasm')==e['fasm_sha256']
 print(f'PASS FPGA: {a["mhz"]:.6f} MHz, strict 185 MHz & exact FASM, mapped replay',flush=True)
def fpga_strict190(tmp):
 e=json.loads((R/'Verification/RISC_V_FPGA_Strict190_Evidence.json').read_text());f=R/'FPGA/native';d=tmp/'FPGA_strict190_target190';d.mkdir(parents=True)
 assert sha(f/'wrapped.v')==e['mapped_netlist_sha256'] and sha(f/'wrapped.json')==e['mapped_json_sha256']
 run([tool('NEXTPNR','nextpnr-xilinx'),'--device','xc7z020clg400-1','--json',f/'wrapped.json','-o',f'xdc={R}/Constraints/fixed.xdc','--sdc',R/'FPGA/strict190/router_cong_target190/target.sdc','--freq','190','--threads','2','--seed','2','--placer-heap-timingweight','30','--placer-heap-critexp','4','--tmg-ripup','--router2-alt-weights','--router2-slack-order','--router2-cong-mult','1.5','--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm'],d,d/'run.log')
 a=audit(d);assert a['timing_complete_internal'] and abs(a['mhz']-e['audit']['mhz'])<1e-6 and sha(d/'routed.fasm')==e['fasm_sha256']
 print(f'PASS FPGA alternate: {a["mhz"]:.6f} MHz strict 190 MHz & exact FASM',flush=True)
def fpga_grade3(tmp):
 from audit_grade3 import audit as audit3
 f=R/'FPGA/native';g=R/'FPGA/grade3/native248';d=tmp/'FPGA_grade3_target248';d.mkdir(parents=True)
 expected=json.loads((g/'grade3_sdf_crosscheck.json').read_text())
 assert sha(f/'wrapped.json')=='197e5e8065eb451248bec813609c75970cbdee39b9c845e60e3d2389eeb2544d'
 run([tool('NEXTPNR','nextpnr-xilinx'),'--device','xc7z020clg400-3','--json',f/'wrapped.json','-o',f'xdc={R}/Constraints/fixed.xdc','--sdc',g/'target.sdc','--freq','248','--threads','2','--seed','2','--placer-heap-timingweight','30','--placer-heap-critexp','4','--tmg-ripup','--router2-alt-weights','--router2-slack-order','--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm','--sdf','routed.sdf'],d,d/'run.log')
 a=audit3(d);assert a['timing_complete_internal'] and abs(a['mhz']-expected['native_report_MHz'])<1e-6 and sha(d/'routed.fasm')==expected['native_fasm_sha256'] and sha(d/'routed.sdf')==expected['sdf_sha256']
 print(f'PASS FPGA -3 scaled model: {a["mhz"]:.6f} MHz strict 248 & exact FASM/SDF',flush=True)
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--asic',action='store_true');p.add_argument('--fpga',action='store_true');p.add_argument('--fpga-strict190',action='store_true');p.add_argument('--fpga-grade3',action='store_true');p.add_argument('--workdir');a=p.parse_args();manifest()
 if a.asic or a.fpga or a.fpga_strict190 or a.fpga_grade3:
  tmp=pathlib.Path(a.workdir or tempfile.mkdtemp()).resolve();tmp.mkdir(parents=True,exist_ok=True); print('Replay work directory:',tmp,flush=True)
  if a.asic:asic(tmp)
  if a.fpga:fpga(tmp)
  if a.fpga_strict190:fpga_strict190(tmp)
  if a.fpga_grade3:fpga_grade3(tmp)
