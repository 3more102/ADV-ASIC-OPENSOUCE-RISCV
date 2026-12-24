"""Isolate PC and ready-port loads from internal state; preserve their exact D and clock connectivity."""
from pathlib import Path
import re,json
p=Path('mapped_x4.v');s=p.read_text()
def driver(q):
 patt=r'\b(DFFHQx4_ASAP7_75t_R)\s+(\S+)\s*\(\s*\.CLK\(([^)]+)\),\s*\.D\(([^)]+)\),\s*\.Q\('+re.escape(q)+r'\)\s*\);'
 m=re.search(patt,s,re.S)
 if not m:raise ValueError('missing unique flop driver '+q)
 return m
evidence=[];decl=[]
for n in range(32):
 q=f'pc[{n}]';m=driver(q);typ,inst,clk,d=m.groups();assert clk=='clk'
 internal=f'pc_internal_{n}';decl.append(f'  wire {internal};')
 # Every internal port-bit use, including feedback data and original DFF Q, is renamed.
 s=s.replace('('+q+')','('+internal+')')
 decl.append(f'  DFFHQx4_ASAP7_75t_SL pc_output_clone_{n} (.CLK({clk}), .D({d}), .Q({q}));')
 evidence.append({'port':q,'base':inst,'clone':f'pc_output_clone_{n}','clock':clk,'same_D':d})
m=re.search(r'assign instr_ready = (state\[\d+\]);',s);assert m
q=m.group(1);d=driver(q);typ,inst,clk,data=d.groups();assert clk=='clk'
s=s.replace(m.group(0),'  DFFHQx4_ASAP7_75t_SL READY_OUT_CLONE (.CLK(clk), .D('+data+'), .Q(instr_ready));')
evidence.append({'port':'instr_ready','base':inst,'clone':'READY_OUT_CLONE','clock':clk,'same_D':data})
# Direct dedicated output registers mapped to same function faster VT.
ports=[]
for q in ['fault','retired','mem_valid']+[f'mem_addr[{n}]' for n in range(2,32)]+[f'mem_wdata[{n}]' for n in range(32)]+[f'mem_wstrb[{n}]' for n in range(4)]:
 m=driver(q);typ,inst,clk,data=m.groups()
 s=s[:m.start()]+m.group(0).replace('_R ','_SL ',1)+s[m.end():]
 ports.append({'port':q,'instance':inst,'clock':clk,'D':data})
s=s.replace('endmodule','\n'+'\n'.join(decl)+'\nendmodule')
Path('mapped_clone.v').write_text(s);Path('clone_evidence.json').write_text(json.dumps({'clones':evidence,'VT_only_direct_outputs':ports},indent=2))
print('clones',len(evidence),'output VT swaps',len(ports))
