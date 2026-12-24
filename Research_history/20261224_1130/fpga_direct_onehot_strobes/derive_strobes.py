from pathlib import Path
import sys,re
base=Path(sys.argv[1]).read_text()
m=re.search(r'localparam ([^;]+);',base);states=dict((n,int(i)) for n,i in re.findall(r'(\w+)=(\d+)',m[1]))
assert len(states)==13 and max(states.values())==12
s=base[:m.start()]+ 'localparam '+', '.join(f"{n}=13'h{1<<i:x}"for n,i in states.items())+';'+base[m.end():]
s=s.replace('reg [3:0] state;', 'reg [12:0] state;')
for n,i in states.items():
 s=re.sub(r'\bstate\s*==\s*'+n+r'\b',f'state[{i}]',s)
 s=re.sub(r'(?m)^(\s*)'+n+r':',lambda m:m[1]+f'state[{i}]:',s)
assert s.count('case(state)')==2;s=s.replace('case(state)','(* parallel_case *) case(1\'b1)')
Path('core.v').write_text(s);Path('gold.v').write_text(base.replace('module riscv_core','module gold_core',1));Path('new.v').write_text(s.replace('module riscv_core','module new_core',1))
