from pathlib import Path
src=Path('core_fast.v').read_text()
def replace(old,new):
 global src
 assert src.count(old)==1,(old,src.count(old));src=src.replace(old,new)
replace('FAULT=5, COMMIT=6;', 'FAULT=5, COMMIT=6, MEM_PREP=7;')
replace('reg write_q;', 'reg write_q, bad_q;\n reg [31:0] mem_addr_q;')
replace('wire [31:0] rhs=rhs_q;', 'wire [31:0] rhs=rhs_q;\n wire [31:0] address_calc = a + addr_imm_q;')
# Compute memory legality exclusively from registered address; keep data/offset mux after the sum register.
start=src.index('   op_load,op_store: begin');end=src.index('   default:bad=1;\n   endcase',start)
src=src[:start]+'''   op_load,op_store: begin mem_op=1; end
'''+src[end:]
replace(' reg [1:0] byte_off;', ''' reg [3:0] prep_mask;
 reg prep_bad;
 always @* begin
   prep_mask=0; prep_bad=0;
   case (1'b1)
     fsel[0]: if(op_store) prep_mask=4'b0001<<mem_addr_q[1:0];
     fsel[1]: begin if(mem_addr_q[0]) prep_bad=1; if(op_store) prep_mask=4'b0011<<mem_addr_q[1:0]; end
     fsel[2]: begin if(mem_addr_q[1:0]!=0) prep_bad=1; if(op_store) prep_mask=4'b1111; end
     fsel[4]: if(!op_load) prep_bad=1;
     fsel[5]: if(!op_load || mem_addr_q[0]) prep_bad=1;
     default: prep_bad=1;
   endcase
 end
 reg [1:0] byte_off;''')
replace('state==COMMIT && write_q && rd!=0', 'state==COMMIT && !bad_q && write_q && rd!=0')
replace('write_q<=0; rhs_q<=0;', 'write_q<=0; bad_q<=0; mem_addr_q<=0; rhs_q<=0;')
start=src.index('     EXEC: begin\n');end=src.index('     MEM: if(mem_ready)',start)
src=src[:start]+'''     EXEC: begin
       if(mem_op) begin
         mem_addr_q<=address_calc; state<=MEM_PREP;
       end else begin
         result_q<=result; pc_q<=nextpc; write_q<=write_rd; bad_q<=bad; state<=COMMIT;
       end
     end
     MEM_PREP: begin
       if(prep_bad) begin state<=FAULT; fault<=1; end
       else begin
         mem_valid<=1; mem_addr<={mem_addr_q[31:2],2'b0};
         mem_wdata<=b<<(8*mem_addr_q[1:0]); mem_wstrb<=prep_mask;
         byte_off<=mem_addr_q[1:0]; state<=MEM;
       end
     end
     COMMIT: begin
       if(bad_q) begin state<=FAULT; fault<=1; end
       else begin pc<=pc_q; retired<=1; state<=FETCH; end
     end
'''+src[end:]
Path('core_splitmem.v').write_text(src)
