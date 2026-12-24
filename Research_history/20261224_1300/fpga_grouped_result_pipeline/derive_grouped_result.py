from pathlib import Path
s=Path('base.v').read_text()
assert s.count('LOAD_PREP=12;')==1
s=s.replace('LOAD_PREP=12;', 'LOAD_PREP=12, RESULT_GROUP=13;')
# Register the known disjoint result classes, then reduce the shallow OR at EXEC.
# Keep the original result decoder for control/bad flags and use it as a reference.
needle=' reg [3:0] prep_mask;'
assert s.count(needle)==1
s=s.replace(needle,''' // Separately registered disjoint result classes.
 reg [31:0] group_jump_q,group_math_q,group_logic_q,group_cmp_q;
 wire [31:0] grouped_value=group_jump_q|group_math_q|group_logic_q|group_cmp_q;
 always @(posedge clk) if(state==RESULT_GROUP) begin
   group_jump_q <= (op_lui ? ui : 32'b0) |
                   (op_auipc ? pc_target : 32'b0) |
                   ((op_jal || op_jalr) ? pc_next4 : 32'b0);
   group_math_q <= ((op_imm || op_reg) && fsel[0] ? alu_calc : 32'b0) |
                   ((op_imm || op_reg) && (fsel[1] || fsel[5]) ? shift_out : 32'b0);
   group_logic_q <= ((op_imm || op_reg) && fsel[4] ? a^rhs : 32'b0) |
                    ((op_imm || op_reg) && fsel[6] ? a|rhs : 32'b0) |
                    ((op_imm || op_reg) && fsel[7] ? a&rhs : 32'b0);
   group_cmp_q <= ((op_imm || op_reg) && fsel[2] ? {31'b0,cmp_sar} : 32'b0) |
                  ((op_imm || op_reg) && fsel[3] ? {31'b0,cmp_ar} : 32'b0);
 end
'''+needle)
assert s.count('result_q<=result;')==1
s=s.replace('result_q<=result;','result_q<=grouped_value;')
assert s.count('CALC1: state<=EXEC;')==1
s=s.replace('CALC1: state<=EXEC;', 'CALC1: state<=RESULT_GROUP;\n       RESULT_GROUP: state<=EXEC;')
Path('core.v').write_text(s)
