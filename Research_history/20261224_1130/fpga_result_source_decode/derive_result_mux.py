from pathlib import Path
import sys
base=Path(sys.argv[1]).read_text()
s=base.replace('reg [31:0] result_q, pc_q;', 'reg [31:0] result_q, pc_q;\n reg [9:0] result_sel_q;')
s=s.replace('wire [31:0] rhs=rhs_q;', '''wire [31:0] rhs=rhs_q;
 // One-hot result source is predecoded at the instruction capture edge.
 // This factors opcode/funct3 selection out of the EXEC result-data cone.
 wire [31:0] flat_result =
       ({32{result_sel_q[0]}} & ui)
     | ({32{result_sel_q[1]}} & pc_target)
     | ({32{result_sel_q[2]}} & pc_next4)
     | ({32{result_sel_q[3]}} & alu_calc)
     | ({32{result_sel_q[4]}} & shift_out)
     | ({32{result_sel_q[5]}} & {31'b0,cmp_sar})
     | ({32{result_sel_q[6]}} & {31'b0,cmp_ar})
     | ({32{result_sel_q[7]}} & (a^rhs))
     | ({32{result_sel_q[8]}} & (a|rhs))
     | ({32{result_sel_q[9]}} & (a&rhs));''')
# Forward references to regs are legal in Verilog but move the assignment after declarations to prevent implicit net warnings.
a=s.index(' // One-hot result source');b=s.index(' reg [31:0] address_calc',a);flat=s[a:b];s=s[:a]+s[b:]
point=' reg [31:0] result, nextpc, addr, storedata;'
s=s.replace(point,flat+'\n'+point)
point='       ir<=instr;'
decode='''       ir<=instr;
       result_sel_q[0] <= instr[6:0]==7'h37;
       result_sel_q[1] <= instr[6:0]==7'h17;
       result_sel_q[2] <= instr[6:0]==7'h6f || instr[6:0]==7'h67;
       result_sel_q[3] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd0;
       result_sel_q[4] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && (instr[14:12]==3'd1 || instr[14:12]==3'd5);
       result_sel_q[5] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd2;
       result_sel_q[6] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd3;
       result_sel_q[7] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd4;
       result_sel_q[8] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd6;
       result_sel_q[9] <= (instr[6:0]==7'h13 || instr[6:0]==7'h33) && instr[14:12]==3'd7;'''
assert s.count(point)==1;s=s.replace(point,decode)
assert s.count('result_q<=result;')==1;s=s.replace('result_q<=result;','result_q<=flat_result;')
Path('core.v').write_text(s);Path('gold.v').write_text(base.replace('module riscv_core','module gold_core',1));Path('new.v').write_text(s.replace('module riscv_core','module new_core',1))
