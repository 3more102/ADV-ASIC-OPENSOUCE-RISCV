// Independently authored educational RV32I datapath; no privileged CSRs or interrupts.
// An instruction is accepted in FETCH; memory uses a single aligned-word ready/valid bus.
module riscv_core #(parameter PIPE=0)(
 input wire clk, reset, instr_valid, input wire [31:0] instr,
 output wire instr_ready, output reg [31:0] pc,
 output reg mem_valid, output reg [31:0] mem_addr, mem_wdata,
 output reg [3:0] mem_wstrb, input wire mem_ready, input wire [31:0] mem_rdata,
 output reg retired, fault);
 localparam FETCH=0, READ=1, EXEC=2, MEM=3, WB=4, FAULT=5, COMMIT=6;
 reg [2:0] state;
 reg [31:0] ir, ra, rb, load_word;
 reg [31:0] result_q, pc_q; reg write_q;
 reg [31:0] rhs_q, addr_imm_q, pc_imm_q; reg sub_q;
 reg [31:0] rhs_add_q, shift_front_q;
 reg [31:0] pc_plus4_q, pc_target_q;
 reg branch_hi_eq, branch_lo_eq, branch_hi_lt_u, branch_hi_lt_s, branch_lo_lt;
 reg [31:0] regs [0:31];
 reg [31:0] rf_valid;
 function [31:0] read_rf;
 input [4:0] index;
 begin read_rf=(index!=0 && rf_valid[index])?regs[index]:32'b0; end
 endfunction
 wire [4:0] rs1=ir[19:15], rs2=ir[24:20], rd=ir[11:7];
 wire [6:0] op=ir[6:0], f7=ir[31:25];
 wire [2:0] f3=ir[14:12];
 reg op_lui;
 reg op_auipc;
 reg op_jal;
 reg op_jalr;
 reg op_branch;
 reg op_imm;
 reg op_reg;
 reg op_load;
 reg op_store;
 reg [7:0] fsel;
 reg fzero, fsub;
 wire [31:0] a=PIPE?ra: read_rf(rs1);
 wire [31:0] b=PIPE?rb: read_rf(rs2);
 wire [31:0] ii={{20{ir[31]}},ir[31:20]},
  si={{20{ir[31]}},ir[31:25],ir[11:7]},
  bi={{19{ir[31]}},ir[31],ir[7],ir[30:25],ir[11:8],1'b0},
  ui={ir[31:12],12'b0},
  ji={{11{ir[31]}},ir[31],ir[19:12],ir[20],ir[30:21],1'b0};
 // Common arithmetic operator, minimizing duplicated add/sub logic.
 wire [31:0] rhs=rhs_q;
 wire is_sub=sub_q;
 wire [31:0] fetch_a=(instr[19:15]!=0 && rf_valid[instr[19:15]])?regs[instr[19:15]]:32'b0;
 wire [31:0] fetch_b=(instr[24:20]!=0 && rf_valid[instr[24:20]])?regs[instr[24:20]]:32'b0;
 wire branch_eq=PIPE==2 ? (branch_hi_eq && branch_lo_eq) : (a==b);
 wire branch_lt_u=PIPE==2 ? (branch_hi_lt_u || (branch_hi_eq && branch_lo_lt)) : (a<b);
 wire branch_lt_s=PIPE==2 ? (branch_hi_lt_s || (branch_hi_eq && branch_lo_lt)) : ($signed(a)<$signed(b));
 function [31:0] bit_reverse;
 input [31:0] x;
 integer k;
 begin for(k=0;k<32;k=k+1) bit_reverse[k]=x[31-k]; end
 endfunction
 wire [31:0] shift_input = PIPE==2 ? shift_front_q : (fsel[1] ? bit_reverse(a) : a);
 wire shift_sign = !fsel[1] && fsub && a[31];
 wire [32:0] shift_extended = $signed({shift_sign,shift_input}) >>> rhs[4:0];
 wire [31:0] shifted_output = fsel[1] ? bit_reverse(shift_extended[31:0]) : shift_extended[31:0];
 wire [31:0] rhs_add = PIPE==2 ? rhs_add_q : (rhs ^ {32{is_sub}});
 wire [32:0] add_ext={a,1'b1}+{rhs_add,is_sub};
 wire [31:0] addval=add_ext[32:1];
 wire [31:0] pc_plus4 = pc_plus4_q;
 wire [31:0] pc_target = pc_target_q;
 reg [31:0] result, nextpc, addr, storedata;
 reg [3:0] mask;
 reg write_rd, mem_op, bad, taken;
 assign instr_ready=state==FETCH;
 always @* begin
   result=0; nextpc=pc_plus4; addr=0; storedata=0; mask=0;
   write_rd=0; mem_op=0; bad=0; taken=0;
   (* parallel_case *) case(1'b1)
   op_lui: begin write_rd=1; result=ui; end
   op_auipc: begin write_rd=1; result=pc_target; end
   op_jal: begin write_rd=1; result=pc_plus4; nextpc=pc_target; end
   op_jalr: begin write_rd=1; result=pc_plus4; nextpc=(a+addr_imm_q)&32'hfffffffe; if(!fsel[0]) bad=1; end
   op_branch: begin
       (* parallel_case *) case(1'b1)
       fsel[0]:taken=branch_eq; fsel[1]:taken=!branch_eq;
       fsel[4]:taken=branch_lt_s; fsel[5]:taken=!branch_lt_s;
       fsel[6]:taken=branch_lt_u; fsel[7]:taken=!branch_lt_u; default:bad=1;
       endcase
       if(taken) nextpc=pc_target;
   end
   op_imm,op_reg: begin
     write_rd=1;
     if(op_reg && !(fzero || (fsub && (fsel[0] || fsel[5])))) bad=1;
     (* parallel_case *) case(1'b1)
       fsel[0]:result=addval;
       fsel[1]:begin result=shifted_output; if(!fzero) bad=1; end
       fsel[2]:result={31'b0,$signed(a)<$signed(rhs)};
       fsel[3]:result={31'b0,a<rhs};
       fsel[4]:result=a^rhs;
       fsel[5]:begin
         result=shifted_output;
         if(!fzero && !fsub) bad=1;
       end
       fsel[6]:result=a|rhs;
       fsel[7]:result=a&rhs;
     endcase
   end
   op_load,op_store: begin
     mem_op=1; addr=a+addr_imm_q;
     (* parallel_case *) case(1'b1)
     fsel[0]: begin if(op_store) mask=4'b0001<<addr[1:0]; end
     fsel[1]: begin if(addr[0]) bad=1; if(op_store) mask=4'b0011<<addr[1:0]; end
     fsel[2]: begin if(addr[1:0]!=0) bad=1; if(op_store) mask=4'b1111; end
     fsel[4]: if(!op_load) bad=1;
     fsel[5]: if(!op_load || addr[0]) bad=1;
     default: bad=1;
     endcase
     storedata=b<<(8*addr[1:0]);
   end
   default:bad=1;
   endcase
   if(nextpc[1:0]!=0) bad=1;
 end
 reg [1:0] byte_off;
 wire [31:0] shifted=load_word>>(8*byte_off);
 reg [31:0] load_result;
 always @* begin
   (* parallel_case *) case(1'b1)
   fsel[0]:load_result={{24{shifted[7]}},shifted[7:0]};
   fsel[1]:load_result={{16{shifted[15]}},shifted[15:0]};
   fsel[2]:load_result=shifted;
   fsel[4]:load_result={24'b0,shifted[7:0]};
   fsel[5]:load_result={16'b0,shifted[15:0]};
   default:load_result=0;
   endcase
 end
 wire rf_we = !reset && ((state==COMMIT && write_q && rd!=0) || (state==WB && op_load && rd!=0));
 wire [31:0] rf_wd = state==WB ? load_result : result_q;
 always @(posedge clk) if(rf_we) regs[rd]<=rf_wd;
 always @(posedge clk) begin
   if(reset) rf_valid<=0;
   else if(rf_we) rf_valid[rd]<=1'b1;
 end

 integer i;
 always @(posedge clk) begin
   if(reset) begin
     state<=FETCH; pc<=0; ir<=0; fsel<=0; fzero<=0; fsub<=0; op_lui<=0; op_auipc<=0; op_jal<=0; op_jalr<=0; op_branch<=0; op_imm<=0; op_reg<=0; op_load<=0; op_store<=0; ra<=0; rb<=0; mem_valid<=0;
     mem_addr<=0; mem_wdata<=0; mem_wstrb<=0; load_word<=0;
     byte_off<=0; retired<=0; fault<=0; result_q<=0; pc_q<=0; write_q<=0; rhs_q<=0; addr_imm_q<=0; pc_imm_q<=0; sub_q<=0; rhs_add_q<=0; shift_front_q<=0; pc_plus4_q<=0; pc_target_q<=0; branch_hi_eq<=0;branch_lo_eq<=0;branch_hi_lt_u<=0;branch_hi_lt_s<=0;branch_lo_lt<=0;
     
   end else begin
     retired<=0;
     case(state)
     FETCH: if(instr_valid) begin
       ir<=instr;
       branch_hi_eq<=fetch_a[31:16]==fetch_b[31:16];
       branch_lo_eq<=fetch_a[15:0]==fetch_b[15:0];
       branch_hi_lt_u<=fetch_a[31:16]<fetch_b[31:16];
       branch_hi_lt_s<=$signed(fetch_a[31:16])<$signed(fetch_b[31:16]);
       branch_lo_lt<=fetch_a[15:0]<fetch_b[15:0];
         rhs_q <= instr[6:0]==7'h33 ? read_rf(instr[24:20]) : {{20{instr[31]}},instr[31:20]};
         rhs_add_q <= (instr[6:0]==7'h33 ?
           read_rf(instr[24:20]) : {{20{instr[31]}},instr[31:20]})
           ^ {32{instr[6:0]==7'h33 && instr[14:12]==0 && instr[31:25]==7'h20}};
         shift_front_q <= instr[14:12]==1 ?
           bit_reverse(read_rf(instr[19:15])) : read_rf(instr[19:15]);

         sub_q <= instr[6:0]==7'h33 && instr[14:12]==0 && instr[31:25]==7'h20;
         addr_imm_q <= instr[6:0]==7'h23 ? {{20{instr[31]}},instr[31:25],instr[11:7]} : {{20{instr[31]}},instr[31:20]};
         pc_plus4_q<=pc+4;
         case(instr[6:0])
           7'h17:pc_target_q<=pc+{instr[31:12],12'b0};
           7'h6f:pc_target_q<=pc+{{11{instr[31]}},instr[31],instr[19:12],instr[20],instr[30:21],1'b0};
           7'h63:pc_target_q<=pc+{{19{instr[31]}},instr[31],instr[7],instr[30:25],instr[11:8],1'b0};
           default:pc_target_q<=pc;
         endcase
op_lui <= instr[6:0]==7'h37;
op_auipc <= instr[6:0]==7'h17;
op_jal <= instr[6:0]==7'h6f;
op_jalr <= instr[6:0]==7'h67;
op_branch <= instr[6:0]==7'h63;
op_imm <= instr[6:0]==7'h13;
op_reg <= instr[6:0]==7'h33;
op_load <= instr[6:0]==7'h03;
op_store <= instr[6:0]==7'h23;
fsel<=8'b1<<instr[14:12]; fzero<=instr[31:25]==0; fsub<=instr[31:25]==7'h20;
       if(PIPE==2) begin
         ra<=read_rf(instr[19:15]);
         rb<=read_rf(instr[24:20]);
       end
       state<=(PIPE==1)?READ:EXEC;
     end
     READ: begin ra<=read_rf(rs1); rb<=read_rf(rs2); state<=EXEC; end
     EXEC: begin
       // Payload fields may update with mem_valid=0. Only handshaken legal requests are externally meaningful.
       if(mem_op) begin
         mem_addr<={addr[31:2],2'b0}; mem_wdata<=storedata;
         mem_wstrb<=mask; byte_off<=addr[1:0];
       end else begin
         result_q<=result; pc_q<=nextpc; write_q<=write_rd;
       end
       if(bad) begin state<=FAULT; fault<=1; end
       else if(mem_op) begin mem_valid<=1; state<=MEM; end
       else state<=COMMIT;
     end
     COMMIT: begin pc<=pc_q; retired<=1; state<=FETCH; end
     MEM: if(mem_ready) begin
       mem_valid<=0; load_word<=mem_rdata; state<=WB;
     end
     WB: begin
       
       pc<=pc+4; retired<=1; state<=FETCH;
     end
     default: begin state<=FAULT; fault<=1; mem_valid<=0; end
     endcase
   end
 end
endmodule
