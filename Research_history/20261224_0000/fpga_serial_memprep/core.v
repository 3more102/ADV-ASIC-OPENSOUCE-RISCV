// Independently authored educational RV32I datapath; no privileged CSRs or interrupts.
// An instruction is accepted in FETCH; memory uses a single aligned-word ready/valid bus.
module riscv_core #(parameter PIPE=0)(
 input wire clk, reset, instr_valid, input wire [31:0] instr,
 output wire instr_ready, output reg [31:0] pc,
 output reg mem_valid, output reg [31:0] mem_addr, mem_wdata,
 output reg [3:0] mem_wstrb, input wire mem_ready, input wire [31:0] mem_rdata,
 output reg retired, fault);
 localparam FETCH=0, READ=1, EXEC=2, MEM=3, WB=4, FAULT=5, COMMIT=6, MEM_PREP=7, ALU_HIGH=8, READ2=9, CALC0=10, CALC1=11, LOAD_PREP=12, READ_B=13, LOAD_ALIGN=14, SELECT_RES=15, DECODE=16, MEM_CHECK=17;
 reg [4:0] state;
 reg [31:0] ir, ra, rb, load_word;
 reg [31:0] res0_q,res1_q,res2_q;
 reg [31:0] result_q, pc_q; reg write_q, bad_q;
 reg [16:0] alu_lo_q;
 reg [31:0] shared_read_bank[0:3];
 reg [31:1] read_sel_q,r2_sel_q;
 integer bank_idx;
 reg [31:0] mem_addr_q;
 reg [31:0] rhs_q, addr_imm_q, pc_imm_q; reg sub_q;
 reg [31:0] regs [0:31];
 reg [31:0] rf_valid;
 function [31:0] read_rf;
 input [4:0] index;
 begin read_rf=(index!=0 && rf_valid[index])?regs[index]:32'b0; end
 endfunction
 function [31:0] masked_bank;
 input [31:0] sel;
 input [1:0] bank;
 integer k;
 begin masked_bank=0;
   for(k=0;k<8;k=k+1)
     if(bank*8+k != 0) masked_bank=masked_bank | (regs[bank*8+k] & {32{sel[bank*8+k]}});
 end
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
 wire [31:0] a=ra;
 wire [31:0] b=rb;
 wire [31:0] ii={{20{ir[31]}},ir[31:20]},
  si={{20{ir[31]}},ir[31:25],ir[11:7]},
  bi={{19{ir[31]}},ir[31],ir[7],ir[30:25],ir[11:8],1'b0},
  ui={ir[31:12],12'b0},
  ji={{11{ir[31]}},ir[31],ir[19:12],ir[20],ir[30:21],1'b0};
 // Common arithmetic operator, minimizing duplicated add/sub logic.
 wire [31:0] rhs=rhs_q;
 reg [31:0] address_calc, pc_next4, pc_target, alu_calc;
 reg [31:0] shift_mid, shift_out;
 reg [8:0] a0[0:3], p0[0:3], n0[0:3], u0[0:3];
 reg [3:0] a_prop_lo,a_prop_hi,p_prop_lo,p_prop_hi,n_prop_lo,n_prop_hi,u_prop_lo,u_prop_hi;
 wire [3:0] a_prop=a_prop_lo&a_prop_hi,p_prop=p_prop_lo&p_prop_hi,n_prop=n_prop_lo&n_prop_hi,u_prop=u_prop_lo&u_prop_hi;
 reg [3:0] less_ab,eq_ab,less_ar,eq_ar;
 reg cmp_ab,cmp_ar,cmp_sab,cmp_sar, equal_ab;
 wire [31:0] bx = rhs ^ {32{sub_q}};
 wire [3:0] ac,pc_c,nc,uc;
 assign ac[0]=0;assign pc_c[0]=0;assign nc[0]=0;assign uc[0]=sub_q;
 genvar k;
 generate for(k=1;k<4;k=k+1) begin:CARRY
 assign ac[k]=a0[k-1][8]|(a_prop[k-1]&ac[k-1]);
 assign pc_c[k]=p0[k-1][8]|(p_prop[k-1]&pc_c[k-1]);
 assign nc[k]=n0[k-1][8]|(n_prop[k-1]&nc[k-1]);
 assign uc[k]=u0[k-1][8]|(u_prop[k-1]&uc[k-1]);
 end endgenerate
 integer chunk;

 wire is_sub=sub_q;
 wire [16:0] alu_low={1'b0,a[15:0]}+{1'b0,bx[15:0]}+is_sub;
 wire [15:0] alu_high=a[31:16]+bx[31:16]+alu_lo_q[16];
 reg [31:0] result, nextpc, addr, storedata;
 reg [3:0] mask;
 reg write_rd, mem_op, bad, taken;
 assign instr_ready=state==FETCH;
 always @* begin
   result=0; nextpc=pc_next4; addr=0; storedata=0; mask=0;
   write_rd=0; mem_op=0; bad=0; taken=0;
   (* parallel_case *) case(1'b1)
   op_lui: begin write_rd=1; result=ui; end
   op_auipc: begin write_rd=1; result=pc_target; end
   op_jal: begin write_rd=1; result=pc_next4; nextpc=pc_target; end
   op_jalr: begin write_rd=1; result=pc_next4; nextpc=address_calc&32'hfffffffe; if(!fsel[0]) bad=1; end
   op_branch: begin
       (* parallel_case *) case(1'b1)
       fsel[0]:taken=equal_ab; fsel[1]:taken=!equal_ab;
       fsel[4]:taken=cmp_sab; fsel[5]:taken=!cmp_sab;
       fsel[6]:taken=cmp_ab; fsel[7]:taken=!cmp_ab; default:bad=1;
       endcase
       if(taken) nextpc=pc_target;
   end
   op_imm,op_reg: begin
     write_rd=1;
     if(op_reg && !(fzero || (fsub && (fsel[0] || fsel[5])))) bad=1;
     (* parallel_case *) case(1'b1)
       fsel[0]:result=alu_calc;
       fsel[1]:begin result=shift_out; if(!fzero) bad=1; end
       fsel[2]:result={31'b0,cmp_sar};
       fsel[3]:result={31'b0,cmp_ar};
       fsel[4]:result=a^rhs;
       fsel[5]:begin
         result=shift_out;
         if(!fzero && !fsub) bad=1;
       end
       fsel[6]:result=a|rhs;
       fsel[7]:result=a&rhs;
     endcase
   end
   op_load,op_store: begin mem_op=1; end
   default:bad=1;
   endcase
   if(nextpc[1:0]!=0) bad=1;
 end
 reg [3:0] prep_mask;
 reg prep_bad;
 reg prep_bad_q; reg [3:0] prep_mask_q; reg [31:0] store_shift_q;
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
 reg [3:0] byte_mask_q;
 reg [31:0] shifted;
 wire [31:0] shift_onehot=({32{byte_mask_q[0]}} & load_word) |
      ({32{byte_mask_q[1]}} & {8'b0,load_word[31:8]}) |
      ({32{byte_mask_q[2]}} & {16'b0,load_word[31:16]}) |
      ({32{byte_mask_q[3]}} & {24'b0,load_word[31:24]});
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
 // Register a one-hot destination enable before the architectural write.
 // Each destination register sees only its own local enable, not the
 // high-fanout commit-state / shared dynamic decoder combination.
 reg [31:1] wr_sel_q, rd_mask_q;
 reg early_write_ok, pre_fault_q, branch_misaligned_q, branch_legal_q;
 wire [1:0] jalr_low = a[1:0]+addr_imm_q[1:0];
 wire opalu_ok = (!op_reg || fzero || (fsub && (fsel[0] || fsel[5]))) &&
                 !(fsel[1] && !fzero) && !(fsel[5] && !fzero && !fsub);
 // Same legal write selection as EXEC, evaluated while arithmetic chunks
 // are produced; the only alignment checks relevant to register writes
 // are JAL/JALR low bits (the PC invariant is word alignment).
 wire early_eligible = op_lui || op_auipc || (op_jal && pc_imm_q[1:0]==0) ||
                      (op_jalr && fsel[0] && !jalr_low[1]) ||
                      ((op_imm || op_reg) && opalu_ok);
 genvar dest;
 generate for(dest=1;dest<32;dest=dest+1) begin: RF_DEST
   always @(posedge clk) if(wr_sel_q[dest]) regs[dest]<=result_q;
 end endgenerate
 always @(posedge clk) begin
   if(reset) wr_sel_q<=0;
   else begin
     wr_sel_q<=0;
     if((state==SELECT_RES && early_write_ok) || (state==LOAD_PREP && op_load)) wr_sel_q<=rd_mask_q;
   end
 end
 always @(posedge clk) begin
   if(reset) rf_valid<=0;
   else rf_valid<=rf_valid|{wr_sel_q,1'b0};
 end
 // Only externally meaningful state and register validity are reset.
 // Data pipeline registers may update on the reset edge; no value can
 // become observable until the new transaction rewrites the stage.
 always @(posedge clk) begin
   case(state)
     FETCH: if(instr_valid) ir<=instr;
     DECODE: begin
       rd_mask_q<=ir[11:7]==0 ? 31'd0 : (32'b1<<ir[11:7])>>1;
       read_sel_q<=((32'b1<<ir[19:15]) & {rf_valid[31:1],1'b0})>>1;
       r2_sel_q<=((32'b1<<ir[24:20]) & {rf_valid[31:1],1'b0})>>1;
         rhs_q <= {{20{ir[31]}},ir[31:20]};
         sub_q <= ir[6:0]==7'h33 && ir[14:12]==0 && ir[31:25]==7'h20;
         addr_imm_q <= ir[6:0]==7'h23 ? {{20{ir[31]}},ir[31:25],ir[11:7]} : {{20{ir[31]}},ir[31:20]};
         case(ir[6:0])
           7'h17:pc_imm_q<={ir[31:12],12'b0};
           7'h6f:pc_imm_q<={{11{ir[31]}},ir[31],ir[19:12],ir[20],ir[30:21],1'b0};
           7'h63:pc_imm_q<={{19{ir[31]}},ir[31],ir[7],ir[30:25],ir[11:8],1'b0};
           default:pc_imm_q<=0;
         endcase
op_lui <= ir[6:0]==7'h37;
op_auipc <= ir[6:0]==7'h17;
op_jal <= ir[6:0]==7'h6f;
op_jalr <= ir[6:0]==7'h67;
op_branch <= ir[6:0]==7'h63;
branch_misaligned_q<=ir[8];
branch_legal_q<=ir[14:12]!=3'd2 && ir[14:12]!=3'd3;
op_imm <= ir[6:0]==7'h13;
op_reg <= ir[6:0]==7'h33;
op_load <= ir[6:0]==7'h03;
op_store <= ir[6:0]==7'h23;
fsel<=8'b1<<ir[14:12]; fzero<=ir[31:25]==0; fsub<=ir[31:25]==7'h20;
       
     end
     READ, READ_B: begin
       for(bank_idx=0;bank_idx<4;bank_idx=bank_idx+1)
         shared_read_bank[bank_idx]<=masked_bank({read_sel_q,1'b0},bank_idx[1:0]);
       if(state==READ) read_sel_q<=r2_sel_q;
       else ra<=shared_read_bank[0]|shared_read_bank[1]|shared_read_bank[2]|shared_read_bank[3];
     end
     READ2: begin
       rb<=shared_read_bank[0]|shared_read_bank[1]|shared_read_bank[2]|shared_read_bank[3];
       if(op_reg) rhs_q<=shared_read_bank[0]|shared_read_bank[1]|shared_read_bank[2]|shared_read_bank[3];
     end
     CALC0: begin
       early_write_ok<=early_eligible;
       pre_fault_q<=!(early_eligible || (op_branch && branch_legal_q));
       if(fsel[1]) shift_mid<=a<<rhs[1:0];
       else if(fsub) shift_mid<=$signed(a)>>>rhs[1:0];
       else shift_mid<=a>>rhs[1:0];
       for(chunk=0;chunk<4;chunk=chunk+1) begin
         a0[chunk]<={1'b0,a[chunk*8+:8]}+{1'b0,addr_imm_q[chunk*8+:8]};
         p0[chunk]<={1'b0,pc[chunk*8+:8]}+{1'b0,pc_imm_q[chunk*8+:8]};
         n0[chunk]<={1'b0,pc[chunk*8+:8]}+(chunk==0?9'd4:9'd0);
         u0[chunk]<={1'b0,a[chunk*8+:8]}+{1'b0,bx[chunk*8+:8]};
         a_prop_lo[chunk]<=&(a[chunk*8+:4]^addr_imm_q[chunk*8+:4]);
         a_prop_hi[chunk]<=&(a[chunk*8+4+:4]^addr_imm_q[chunk*8+4+:4]);
         p_prop_lo[chunk]<=&(pc[chunk*8+:4]^pc_imm_q[chunk*8+:4]);
         p_prop_hi[chunk]<=&(pc[chunk*8+4+:4]^pc_imm_q[chunk*8+4+:4]);
         n_prop_lo[chunk]<=&(pc[chunk*8+:4]^(chunk==0?4'd4:4'd0));
         n_prop_hi[chunk]<=&pc[chunk*8+4+:4];
         u_prop_lo[chunk]<=&(a[chunk*8+:4]^bx[chunk*8+:4]);
         u_prop_hi[chunk]<=&(a[chunk*8+4+:4]^bx[chunk*8+4+:4]);
         less_ab[chunk]<=a[chunk*8+:8]<b[chunk*8+:8];
         eq_ab[chunk]<=a[chunk*8+:8]==b[chunk*8+:8];
         less_ar[chunk]<=a[chunk*8+:8]<rhs[chunk*8+:8];
         eq_ar[chunk]<=a[chunk*8+:8]==rhs[chunk*8+:8];
       end
       
     end
     CALC1: begin
       if(fsel[1]) shift_out<=shift_mid<<{rhs[4:2],2'b00};
       else if(fsub) shift_out<=$signed(shift_mid)>>>{rhs[4:2],2'b00};
       else shift_out<=shift_mid>>{rhs[4:2],2'b00};
       for(chunk=0;chunk<4;chunk=chunk+1) begin
         address_calc[chunk*8+:8]<=a0[chunk][7:0]+ac[chunk];
         pc_target[chunk*8+:8]<=p0[chunk][7:0]+pc_c[chunk];
         pc_next4[chunk*8+:8]<=n0[chunk][7:0]+nc[chunk];
         alu_calc[chunk*8+:8]<=u0[chunk][7:0]+uc[chunk];
       end
       equal_ab<=&eq_ab;
       cmp_ab<=less_ab[3] | (eq_ab[3]&less_ab[2]) | ((&eq_ab[3:2])&less_ab[1]) | ((&eq_ab[3:1])&less_ab[0]);
       cmp_ar<=less_ar[3] | (eq_ar[3]&less_ar[2]) | ((&eq_ar[3:2])&less_ar[1]) | ((&eq_ar[3:1])&less_ar[0]);
       cmp_sab<=a[31]!=b[31] ? a[31] : (less_ab[3] | (eq_ab[3]&less_ab[2]) | ((&eq_ab[3:2])&less_ab[1]) | ((&eq_ab[3:1])&less_ab[0]));
       cmp_sar<=a[31]!=rhs[31] ? a[31] : (less_ar[3] | (eq_ar[3]&less_ar[2]) | ((&eq_ar[3:2])&less_ar[1]) | ((&eq_ar[3:1])&less_ar[0]));
       
     end
     EXEC: begin
       if(mem_op) mem_addr_q<=address_calc;
       else begin
         res0_q<=({32{op_lui}} & ui) | ({32{op_auipc}} & pc_target) |
                 ({32{op_jal || op_jalr}} & pc_next4);
         res1_q<=({32{(op_imm || op_reg) && fsel[0]}} & alu_calc) |
                 ({32{(op_imm || op_reg) && (fsel[1] || fsel[5])}} & shift_out) |
                 {31'b0, (op_imm || op_reg) && ((fsel[2] && cmp_sar) || (fsel[3] && cmp_ar))};
         res2_q<=({32{(op_imm || op_reg) && fsel[4]}} & (a^rhs)) |
                 ({32{(op_imm || op_reg) && fsel[6]}} & (a|rhs)) |
                 ({32{(op_imm || op_reg) && fsel[7]}} & (a&rhs));
         pc_q<=nextpc; write_q<=write_rd; bad_q<=pre_fault_q || (op_branch && taken && branch_misaligned_q);
       end
     end
     SELECT_RES: result_q<=res0_q|res1_q|res2_q;
     MEM_CHECK: begin
       byte_mask_q<=4'b0001<<mem_addr_q[1:0];
       prep_bad_q<=prep_bad; prep_mask_q<=prep_mask;
       store_shift_q<=b<<(8*mem_addr_q[1:0]);
     end
     MEM: if(mem_ready) load_word<=mem_rdata;
     LOAD_ALIGN: shifted<=shift_onehot;
     LOAD_PREP: result_q<=load_result;
     default: begin end
   endcase
 end
 always @(posedge clk) begin
   if(reset) begin
     state<=FETCH; pc<=0; mem_valid<=0; mem_addr<=0; mem_wdata<=0;
     mem_wstrb<=0; retired<=0; fault<=0;
   end else begin
     retired<=0;
     case(state)
       FETCH: if(instr_valid) state<=DECODE;
       DECODE: state<=READ;
       READ: state<=READ_B;
       READ_B: state<=READ2;
       READ2: state<=CALC0;
       CALC0: state<=CALC1;
       CALC1: state<=EXEC;
       EXEC: if(mem_op) state<=MEM_CHECK; else state<=SELECT_RES;
       SELECT_RES: state<=COMMIT;
       MEM_CHECK: state<=MEM_PREP;
       MEM_PREP: if(prep_bad_q) begin state<=FAULT; fault<=1; end
                 else begin mem_valid<=1; mem_addr<={mem_addr_q[31:2],2'b0};
                   mem_wdata<=store_shift_q; mem_wstrb<=prep_mask_q; state<=MEM; end
       COMMIT: if(bad_q) begin state<=FAULT; fault<=1; end
               else begin pc<=pc_q; retired<=1; state<=FETCH; end
       MEM: if(mem_ready) begin mem_valid<=0; state<=op_load ? LOAD_ALIGN : WB; end
       LOAD_ALIGN: state<=LOAD_PREP;
       LOAD_PREP: state<=WB;
       WB: begin pc<=pc_next4; retired<=1; state<=FETCH; end
       default: begin state<=FAULT; fault<=1; mem_valid<=0; end
     endcase
   end
 end
endmodule
