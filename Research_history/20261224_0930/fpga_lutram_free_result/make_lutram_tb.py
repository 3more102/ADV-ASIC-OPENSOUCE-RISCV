"""Recover independently each mapped LUTRAM replica bit from actual JSON.
No added RTL/ports; testbench observes primitive memory model state.
"""
import json,re
from pathlib import Path
d=json.load(open('wrapped.json'));m=next(m for k,m in d['modules'].items() if k.startswith('$paramod') and 'riscv_core' in k)
data=m['netnames']['result_q']['bits'];addr=m['netnames']['ir']['bits'][7:12]
copies={0:{},1:{}}; en=set();clock=set();ports={}
for n,c in m['cells'].items():
 if c['type']!='RAM32M':continue
 mt=re.fullmatch(r'regs\.(0|1)\.(\d+)',n);assert mt,n
 rep=int(mt[1]);co=c['connections'];assert co['ADDRD']==addr
 en.add(tuple(co['WE']));clock.add(tuple(co['WCLK']))
 ports[n]={'write_addr':co['ADDRD'],'write_enable':co['WE'],'clock':co['WCLK'],'write_bits':{}}
 for letter in 'ABC':
  for i,b in enumerate(co['DI'+letter]):
   if b=='x':continue
   assert b in data,(n,letter,b)
   k=data.index(b);assert k not in copies[rep]
   copies[rep][k]=(n,letter.lower(),i);ports[n]['write_bits'][str(k)]=letter+str(i)
assert len(ports)==12 and len(en)==len(clock)==1 and all(set(x)==set(range(32)) for x in copies.values())
src=Path('base_mapped_state_tb.v').read_text()
a=src.index(' wire [31:0] actual_rf [0:31];');b=src.index(' reg [31:0] expected',a)
lines=[' wire [31:0] actual_rf [0:31];',' wire [31:0] copy_rf [0:31];',' assign actual_rf[0]=32\'b0;',' assign copy_rf[0]=32\'b0;']
for rep,label in [(0,'actual_rf'),(1,'copy_rf')]:
 for r in range(1,32):
  bits=[]
  for k in reversed(range(32)):
   name,bank,i=copies[rep][k];bits.append(f'dut.u.\\{name} .mem_{bank}[{2*r+i}]')
  lines.append(f' assign {label}[{r}]=dut.u.rf_valid[{r}] ? '+'{'+','.join(bits)+"} : 32'b0;")
src=src[:a]+'\n'.join(lines)+'\n'+src[b:]
src=src.replace('if(actual_rf[i]!==expected[i])','if((actual_rf[i]!==expected[i]) || (copy_rf[i]!==expected[i]))')
src=src.replace('register_values_checked=%0d",PIPE,rows,rows*32','register_values_checked=%0d replica_values_checked=%0d",PIPE,rows,rows*32,rows*64')
Path('lutram_mapped_state_tb.v').write_text(src)
Path('lutram_mapping_evidence.json').write_text(json.dumps({'scope':'primitive simulation storage observation; two replicated memories, per-bit write mapping derived from JSON','ram32m':len(ports),'replica_bit_counts':[len(copies[x]) for x in sorted(copies)],'write_addr_net_ids':addr,'ports':ports},indent=2)+'\n')
print('PASS exact 32 data bits per replica and common 5-bit write address/enable/clock')
