#!/usr/bin/env python3
"""Recreate the independently authored RISC-V timing study. No network or package installs."""
import argparse, pathlib, subprocess, sys, os, json
FILES=__FILES__
VARIANTS={'base':('core_v1.v',0,'tb.v'),'opt':('core_v1.v',1,'tb.v'),'fused':('core.v',2,'tb.v'),'lazy':('core_lazy.v',2,'lazy_tb.v'),'decode':('core_decode.v',2,'lazy_tb.v'),'commit':('core_commit.v',2,'lazy_tb.v'),'fast':('core_fast.v',2,'lazy_tb.v'),'lean':('core_lean.v',2,'lazy_tb.v')}
def run(cmd,cwd,log,env=None):
 with open(pathlib.Path(cwd)/log,'w',encoding='utf8') as f:
  subprocess.run(cmd,cwd=cwd,stdout=f,stderr=subprocess.STDOUT,env=env,check=True)
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--emit',required=True,help='New empty output directory')
 p.add_argument('--proof',action='store_true',help='Run the limited adder/one-hot combinational SAT contract');p.add_argument('--verify',action='store_true');p.add_argument('--iverilog',default='iverilog');p.add_argument('--vvp',default='vvp');p.add_argument('--ivl-dir')
 p.add_argument('--asic',action='store_true');p.add_argument('--asic-global',action='store_true',help='Run global-route hold/setup repair and estimated frequency sweep without detailed route');p.add_argument('--fpga',action='store_true');p.add_argument('--variant',action='append',choices=VARIANTS)
 p.add_argument('--yosys',default='yosys');p.add_argument('--openroad',default='openroad');p.add_argument('--platform',help='Nangate45 directory containing lib, lef, tracks, setRC and RCX model')
 p.add_argument('--nextpnr',default='nextpnr-xilinx');p.add_argument('--seed',type=int,action='append');p.add_argument('--weight',type=int,default=10)
 a=p.parse_args(); root=pathlib.Path(a.emit).resolve()
 if root.exists():p.error('refusing to overwrite an existing directory')
 root.mkdir(parents=True)
 for name,data in FILES.items():
  path=root/name;path.parent.mkdir(parents=True,exist_ok=True);path.write_text(data,encoding='utf8')
 print('Created',root)
 if a.proof:run([a.yosys,'-Q','-T','-p','read_verilog arithmetic_contract.v; prep -top arithmetic_contract; sat -prove ok 1 -verify -show-inputs'],root,'arithmetic_contract.log')
 for var in a.variant or list(VARIANTS):
  src,pipe,tb=VARIANTS[var];w=root/var;w.mkdir()
  if a.verify:
   for typ,bench in [('vectors',tb),('program','program_tb.v'),('negative','negative_tb.v')]:
    cmd=[a.iverilog]+(['-B',a.ivl_dir] if a.ivl_dir else [])+['-g2012','-s','tb',f'-Ptb.PIPE={pipe}','-o',str(w/(typ+'.vvp')),src,bench]
    run(cmd,root,var+'/'+typ+'_compile.log')
    run([a.vvp,str(w/(typ+'.vvp'))],root,var+'/'+typ+'_test.log')
  if a.asic or a.asic_global:
   if not a.platform:p.error('--asic requires --platform')
   platform=pathlib.Path(a.platform).resolve();lib=platform/'lib/NangateOpenCellLibrary_typical.lib'
   # Preserve base and opt original filename for reproducible netlist naming.
   (w/'rtl.v').write_text((root/src).read_text())
   run([a.yosys,'-Q','-T','-p',f'read_verilog rtl.v; chparam -set PIPE {pipe} riscv_core; synth -top riscv_core -flatten; dfflibmap -liberty "{lib}"; abc -liberty "{lib}"; clean; stat -liberty "{lib}"; write_verilog -noattr mapped.v'],w,'asic_synth.log')
   run([a.yosys,'-Q','-T','-p',f'read_liberty -lib "{lib}"; read_verilog mapped.v; hierarchy -top riscv_core; hilomap -singleton -hicell LOGIC1_X1 Z -locell LOGIC0_X1 Z; write_verilog -noattr mapped_tie.v'],w,'tie.log')
   env=dict(os.environ,PLATFORM=str(platform))
   run([a.openroad,'-exit','../asic.tcl'],w,'prepare.log',env)
   if a.asic_global:
    env['MODE']='joint'
    run([a.openroad,'-exit','../global_only.tcl'],w,'joint_global.log',env)
    run([a.openroad,'-exit','../global_freq.tcl'],w,'joint_global_freq.log',env)
   for mode in (['baseline','joint'] if var=='base' else ['joint']) if a.asic else []:
    env['MODE']=mode
    run([a.openroad,'-exit','../finish.tcl'],w,mode+'.log',env)
    run([a.openroad,'-exit','../frequency.tcl'],w,mode+'.freq.log',env)
    run([a.openroad,'-exit','../timing_check.tcl'],w,mode+'.audit.log',env)
  if a.fpga:
   (w/'rtl.v').write_text((root/src).read_text())
   run([a.yosys,'-Q','-T','-p',f'read_verilog rtl.v ../fpga_top.v; chparam -set PIPE {pipe} top; synth_xilinx -family xc7 -top top -nodsp; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v'],w,'wrapped_synth.log')
   for seed in a.seed or [1,2,3]:
    route=w/f'sweep{seed}';route.mkdir()
    cmd=[a.nextpnr,'--device','xc7z020clg400-1','--json','../wrapped.json','-o','xdc=../../fixed.xdc','--sdc','../../fpga.sdc','--freq','100','--timing-allow-fail','--threads','2','--seed',str(seed),'--placer-heap-timingweight',str(a.weight),'--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm']
    run(cmd,route,'run.log')
    data=json.load(open(route/'report.json')); print(var,seed,'native Fmax',data['fmax'],'not hardware signoff; allow-fail may return 0')
 print('Done. Review native logs, coverage and constraints. No automatic signoff declaration.')
if __name__=='__main__':main()
