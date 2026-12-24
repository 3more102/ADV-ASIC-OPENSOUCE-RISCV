import re, json, sys
from pathlib import Path
P=Path(sys.argv[1]); D=Path(__file__).resolve().parent
def parsed(s):
 return {m[1]:(m[0],tuple(sorted(re.findall(r'\.([^\s(]+)\s*\(\s*([^)]*?)\s*\)',m[2])))) for m in re.findall(r'(?ms)^\s*(\w+_ASAP7_75t_\w+)\s+(\\?[^\s(]+)\s*\((.*?)\);',s)}
A=parsed((P/'ASIC/asap7_corner_2276/routed.v').read_text());B=parsed((D/'routed.v').read_text())
assert set(A)==set(B)
chg=[(n,A[n][0],B[n][0]) for n in A if A[n]!=B[n]]
assert len(A)==8793 and len(chg)==7 and all(A[n][1]==B[n][1] and n.startswith('clkbuf_leaf_') for n,_,_ in chg),chg
def defs(s):
 c=s.split('\nCOMPONENTS ')[1].split('\nEND COMPONENTS')[0]
 v={n:(m,xy,o) for n,m,xy,o in re.findall(r'(?m)^\s*- (\S+) (\S+).*?\+ (?:PLACED|FIXED) \( (\d+ \d+) \) (\S+)',c)}
 return v,s.split('\nPINS ')[1].split('\nEND PINS')[0]
A1,p1=defs((P/'ASIC/asap7_corner_2276/routed.def').read_text());B1,p2=defs((D/'routed.def').read_text())
assert len(A1)==len(B1)==8793 and set(A1)==set(B1)
assert p1==p2
changed=[n for n in A1 if A1[n]!=B1[n]]
assert len(changed)==9
result={'instances':len(A),'exact_unchanged_pin_connectivity':True,'changed_masters':chg,'pin_section_exact':True,'changed_placed_instances':len(changed),'changed_placements':[{'inst':n,'before':A1[n],'after':B1[n]}for n in changed]}
assert json.loads((D/'physical_contract.json').read_text())==json.loads(json.dumps(result))
print('PASS 8793 instances and exact terminal connectivity, 7 resized clock masters, 9 placement records, exact pins.')
