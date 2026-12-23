from pathlib import Path
import sys,json,hashlib
w=Path('/workspace/scratch/28f8c030598d/riscv-own');sys.path.insert(0,str(w));from extreme_opt_long import test,run,I,P,Y,N,audit
q=Path('/tmp/fpga_lutram_read');src=q/'core_carry_lutram.v';tests=test(q,src,w/'core_carry_bankselect.v');(q/'tests.json').write_text(json.dumps(tests,indent=2));print(tests,flush=True)
run([Y,'-Q','-T','-p',f'read_verilog {src} {w}/fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top -nodsp -nowidelut; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v'],q,q/'synth.log')
(q/'fpga_tb_long.v').write_text((w/'fpga_tb.v').read_text().replace('repeat(8) @(negedge clk);','repeat(16) @(negedge clk);'))
run([I/'bin/iverilog','-B',I/'lib/x86_64-linux-gnu/ivl','-g2012','-DMAPPED','-s','tb','-o',q/'wrapper.vvp',q/'wrapped.v',P/'oss-cad-suite/share/yosys/xilinx/cells_sim.v',q/'fpga_tb_long.v'],w,q/'wrapper.compile.log')
run([I/'bin/vvp',q/'wrapper.vvp'],w,q/'wrapper.log');assert (q/'wrapper.log').read_text().startswith('PASS');print((q/'wrapper.log').read_text(),flush=True)
f=190;d=q/'router_lutram_target190';d.mkdir(exist_ok=True);(d/'target.sdc').write_text(f'create_clock -name clk -period {1000/f:.12f} [get_ports clk]\n');cmd=[N,'--device','xc7z020clg400-1','--json',q/'wrapped.json','-o',f'xdc={w}/fixed.xdc','--sdc','target.sdc','--freq',f,'--threads',2,'--seed',2,'--placer-heap-timingweight',30,'--placer-heap-critexp',4,'--tmg-ripup','--router2-alt-weights','--router2-slack-order','--router2-cong-mult',1.5,'--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm'];(q/'route_cmd.json').write_text(json.dumps(list(map(str,cmd))));rc=run(cmd,d,d/'run.log',timeout=400,required=False);(d/'route.exit').write_text(str(rc)+'\n');print('strict190 exit',rc,flush=True)
if rc==0:
 x=audit(d);(d/'audit.json').write_text(json.dumps(x,indent=2));print(x,flush=True)
