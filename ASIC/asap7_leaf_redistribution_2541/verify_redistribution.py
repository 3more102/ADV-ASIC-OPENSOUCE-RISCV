"""Exact changed-clock topology proof, not timing/physical signoff."""
import re,json,sys
from pathlib import Path
old=Path(sys.argv[1]); new=Path(sys.argv[2]); selection=json.loads(Path(sys.argv[3]).read_text())
def parse(s):
 return {m[1]:(m[0],dict(re.findall(r'\.([^\s(]+)\s*\(\s*([^)]*?)\s*\)',m[2]))) for m in re.findall(r'(?ms)^\s*(\w+_ASAP7_75t_\w+)\s+(\\?[^\s(]+)\s*\((.*?)\);',s)}
a=parse((old/'routed.v').read_text()); b=parse((new/sys.argv[4]).read_text())
assert len(a)==len(b)==8805 and set(a)==set(b)
pins=(old/'routed.def').read_text().split('\nPINS ')[1].split('\nEND PINS')[0]
pin_names=set(re.findall(r'(?m)^\s*- (\S+) \+ NET',pins))
assert pins==(new/sys.argv[5]).read_text().split('\nPINS ')[1].split('\nEND PINS')[0]
outpins=[]
for m in selection['moves']:
 n=m['sink']; t,term=b[n];oldterm=a[n][1];assert t==a[n][0] and oldterm['CLK']==m['old_clock'] and term['CLK']==m['new_clock']
 assert term.get('Q') not in pin_names and oldterm.get('Q') not in pin_names
 src=f"clkbuf_leaf_{m['source']}_clk";dst=f"clkbuf_leaf_{m['destination']}_clk"
 assert a[src][1]['A']==a[dst][1]['A'] and a[src][1]['Y']==m['old_clock'] and a[dst][1]['Y']==m['new_clock']
 term['CLK']=oldterm['CLK']
for i,vt in [(27,'L'),(33,'L'),(32,'L'),(53,'SL')]:
 n=f'clkbuf_leaf_{i}_clk';assert a[n][0]==f'BUFx8_ASAP7_75t_{vt}' and b[n][0]==f'BUFx12_ASAP7_75t_{vt}' and a[n][1]==b[n][1]
 b[n]=(a[n][0],b[n][1])
assert a==b
res={'instances':len(a),'unchanged_top_pins':172,'exact_normalized_map':True,'moved_internal_clock_pins':len(selection['moves']),'destination_master_resize_count':4,'output_flip_flop_clock_changes':0,'same_parent_clock_topology':True}
(new/'redistribution_contract.json').write_text(json.dumps(res,indent=2))
print('PASS',res)
