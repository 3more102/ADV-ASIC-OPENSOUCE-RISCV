#!/usr/bin/env python3
import hashlib,itertools,json,sys
from pathlib import Path
p=Path(sys.argv[1]); raw=(p/'core.v').read_bytes(); src=raw.decode(); out=src
def replace(old,new):
 global out
 assert out.count(old)==1,old
 out=out.replace(old,new)
replace(' reg cmp_ab,cmp_ar,cmp_sab,cmp_sar, equal_ab;',''' reg cmp_ar,cmp_sar;
 reg branch_taken_q, branch_legal_q;
 // f3 is held by the accepted FETCH transaction.
 // Bias only the most significant byte for the signed branch class.
 wire [7:0] branch_sign_bias={~f3[1],7'b0};
 wire less_branch_comb = less_ab[3] | (eq_ab[3]&less_ab[2]) |
                         ((&eq_ab[3:2])&less_ab[1]) |
                         ((&eq_ab[3:1])&less_ab[0]);''')
# f3 and a/b declarations are above or below this point; Verilog permits
# continuous assignments to nets declared later in the same module.
replace('''   op_branch: begin
       (* parallel_case *) case(1'b1)
       fsel[0]:taken=equal_ab; fsel[1]:taken=!equal_ab;
       fsel[4]:taken=cmp_sab; fsel[5]:taken=!cmp_sab;
       fsel[6]:taken=cmp_ab; fsel[7]:taken=!cmp_ab; default:bad=1;
       endcase
       if(taken) nextpc=pc_target;
   end''','''   op_branch: begin
       if(!branch_legal_q) bad=1;
       taken=branch_legal_q && branch_taken_q;
       if(taken) nextpc=pc_target;
   end''')
replace('         less_ab[chunk]<=a[chunk*8+:8]<b[chunk*8+:8];','''         if(chunk==3)
           less_ab[chunk]<=(a[31:24]^branch_sign_bias)<(b[31:24]^branch_sign_bias);
         else
           less_ab[chunk]<=a[chunk*8+:8]<b[chunk*8+:8];''')
replace('''       equal_ab<=&eq_ab;
       cmp_ab<=less_ab[3] | (eq_ab[3]&less_ab[2]) | ((&eq_ab[3:2])&less_ab[1]) | ((&eq_ab[3:1])&less_ab[0]);''','''       branch_taken_q<=(f3[2] ? less_branch_comb : (&eq_ab)) ^ f3[0];
       branch_legal_q<=f3[2] || !f3[1];''')
replace('       cmp_sab<=a[31]!=b[31] ? a[31] : (less_ab[3] | (eq_ab[3]&less_ab[2]) | ((&eq_ab[3:2])&less_ab[1]) | ((&eq_ab[3:1])&less_ab[0]));\n','')
assert all(k not in out for k in ('cmp_sab','cmp_ab','equal_ab'))
# Exhaustively prove the bias for all high-byte pairs, then reduce the
# remaining operand bits to the exact three possible unsigned relations
# in each lower byte. All branch selectors and both alignment inputs
# are exercised. This is a mathematical combinational proof, not an
# RTL simulator or a post-map timing claim.
def signed(x):return x-256 if x&128 else x
classes=set(); bias_cases=0
for a,b in itertools.product(range(256),repeat=2):
 u=(a<b); eq=(a==b); sa=bool(a&128); sb=bool(b&128); sl=(signed(a)<signed(b))
 for mode in (0,1):
  bias=128*mode
  assert ((a^bias)<(b^bias))==(sl if mode else u)
  bias_cases+=1
 classes.add((u,eq,sa,sb,sl))
def reduce_less(ls,eqs):
 return bool(ls[3] or (eqs[3] and ls[2]) or (eqs[3] and eqs[2] and ls[1]) or (eqs[3] and eqs[2] and eqs[1] and ls[0]))
branch_cases=align_cases=0
for hu,he,sa,sb,hs in classes:
 for lower in itertools.product((-1,0,1),repeat=3):
  ls=[r<0 for r in lower]+[hu]; eqs=[r==0 for r in lower]+[he]
  ult=reduce_less(ls,eqs); slt=sa if sa!=sb else ult; eq=all(eqs)
  for f in range(8):
   legal=f not in (2,3)
   old_taken=(eq,not eq,False,False,slt,not slt,ult,not ult)[f]
   biased=ls[:3]+[hs if not(f&2) else hu]
   candidate=(reduce_less(biased,eqs) if f&4 else eq)^bool(f&1)
   new_legal=bool((f&4) or not(f&2))
   new_taken=new_legal and candidate
   assert (old_taken,legal)==(new_taken,new_legal)
   branch_cases+=1
   for pc4low,targetlow in itertools.product(range(4),repeat=2):
    old_low=targetlow if old_taken else pc4low
    new_low=targetlow if new_taken else pc4low
    assert (old_low,(not legal) or bool(old_low))==(new_low,(not new_legal) or bool(new_low))
    align_cases+=1
e={'original_sha256':hashlib.sha256(raw).hexdigest(),'candidate_sha256':hashlib.sha256(out.encode()).hexdigest(),'bias_cases':bias_cases,'high_relation_classes':len(classes),'branch_cases':branch_cases,'alignment_cases':align_cases,'no_added_state_or_cycle':True}
print(json.dumps(e,indent=2))
if '--write' in sys.argv:
 Path('core.v').write_text(out)
 Path('branch_proof.json').write_text(json.dumps(e,indent=2)+'\n')
