from pathlib import Path
s=Path('core_ungated.v').read_text()
def sub(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b)
sub('FAULT=5, COMMIT=6;','FAULT=5, COMMIT=6, SHIFT=7;')
sub('reg write_q;', 'reg write_q;\n reg [31:0] shift_q;')
sub('wire is_sub=sub_q;', '''wire is_sub=sub_q;
 wire is_shift=(op_reg||op_imm)&&(fsel[1]||fsel[5]);
 wire [31:0] shift_lo=fsel[1] ? a<<rhs[1:0] : (fsub ? $unsigned($signed(a)>>>rhs[1:0]) : a>>rhs[1:0]);
 wire [4:0] shift_hi_amt={rhs[4:2],2'b0};
 wire [31:0] shift_hi=fsel[1] ? shift_q<<shift_hi_amt : (fsub ? $unsigned($signed(shift_q)>>>shift_hi_amt) : shift_q>>shift_hi_amt);''')
sub('fsel[1]:begin result=a<<rhs[4:0]; if(!fzero) bad=1; end','fsel[1]:begin if(!fzero) bad=1; end')
sub('if(fsub) result=$signed(a)>>>rhs[4:0]; else result=a>>rhs[4:0];','// Shift data is produced in the dedicated SHIFT stage.')
sub('write_q<=0; rhs_q<=0;','write_q<=0; shift_q<=0; rhs_q<=0;')
sub('''       else if(mem_op) begin mem_valid<=1; state<=MEM; end
       else state<=COMMIT;
     end
''','''       else if(mem_op) begin mem_valid<=1; state<=MEM; end
       else if(is_shift) begin shift_q<=shift_lo; state<=SHIFT; end
       else state<=COMMIT;
     end
     SHIFT: begin result_q<=shift_hi; pc_q<=pc+4; write_q<=1; state<=COMMIT; end
''')
Path('core_shiftpipe.v').write_text(s)
