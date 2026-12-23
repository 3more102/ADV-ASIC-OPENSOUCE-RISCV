// Independently authored educational RV32I datapath; no privileged CSRs or interrupts.
// An instruction is accepted in FETCH; memory uses a single aligned-word ready/valid bus.
module riscv_core #(parameter PIPE=0)(
 input wire clk, reset, instr_valid, input wire [31:0] instr,
 output wire instr_ready, output reg [31:0] pc,
 output reg mem_valid, output reg [31:0] mem_addr, mem_wdata,
 output reg [3:0] mem_wstrb, input wire mem_ready, input wire [31:0] mem_rdata,
 output reg retired, fault);
 localparam FETCH=0, READ=1, EXEC=2, MEM=3, WB=4, FAULT=5, COMMIT=6, MEM_PREP=7, DECODE=8, READ2=9, CALC0=10, CALC1=11, LOAD_PREP=12, CALC_PREFIX=13, ALU_PICK=14, LOAD_ALIGN=15;
 reg [3:0] state;
 reg [31:0] ir, ra, rb, load_word;
 reg [31:0] result_q, pc_q; reg write_q, bad_q;
 reg [16:0] alu_lo_q;
 reg [31:0] bank_a[0:3],bank_b[0:3];
 reg [31:1] r1_sel_q,r2_sel_q;
 integer bank_idx;
 reg [31:0] mem_addr_q;
 reg [31:0] rhs_q, addr_imm_q, pc_imm_q, bx_q; reg sub_q;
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
 reg [31:0] shift_mid, shift_mid2, shift_out;
 reg [4:0] a0[0:7], p0[0:7], n0[0:7], u0[0:7];
 reg [7:0] a_prop,p_prop,n_prop,u_prop;
 reg [7:0] less_ab,eq_ab,less_ar,eq_ar;
 reg cmp_ab,cmp_ar,cmp_sab,cmp_sar, equal_ab;
 wire [31:0] bx = bx_q;
 // Prefix phase registers carry-in for each 4-bit group.
 wire [7:0] ag,pg,ng,ug;
 genvar k;
 generate for(k=0;k<8;k=k+1)begin: GEN
  assign ag[k]=a0[k][4];assign pg[k]=p0[k][4];
  assign ng[k]=n0[k][4];assign ug[k]=u0[k][4];
 end endgenerate
 function [7:0] prefix_carry;
 input [7:0] g,p;input cin;
 reg [7:0] g1,p1,g2,p2,g3,p3;
 begin
   g1=g|(p&(g<<1));p1=p&(p<<1);
   g2=g1|(p1&(g1<<2));p2=p1&(p1<<2);
   g3=g2|(p2&(g2<<4));
   // Carry entering each group: prefix generate or propagate incoming carry.
   prefix_carry[0]=cin;
   prefix_carry[1]=g3[0]|(p[0]&cin);
   prefix_carry[2]=g3[1]|((&p[1:0])&cin);
   prefix_carry[3]=g3[2]|((&p[2:0])&cin);
   prefix_carry[4]=g3[3]|((&p[3:0])&cin);
   prefix_carry[5]=g3[4]|((&p[4:0])&cin);
   prefix_carry[6]=g3[5]|((&p[5:0])&cin);
   prefix_carry[7]=g3[6]|((&p[6:0])&cin);
 end endfunction
 function less_group;
 input [7:0] lt,eq;
 integer l;
 begin less_group=lt[7];for(l=6;l>=0;l=l-1)begin
   if ((eq >> (l+1)) == (8'hff >> (l+1))) less_group=less_group|lt[l];
 end end
 endfunction
 reg [7:0] ac,pc_c,nc,uc;
 integer chunk;

 wire is_sub=sub_q;
 wire [16:0] alu_low={1'b0,a[15:0]}+{1'b0,bx[15:0]}+is_sub;
 wire [15:0] alu_high=a[31:16]+bx[31:16]+alu_lo_q[16];
 reg [31:0] result, nextpc, addr, storedata;
 reg [3:0] mask;
 reg write_rd, mem_op, bad, taken;
 assign instr_ready=state==FETCH;
 reg [31:0] alu_pick_q;
 reg branch_taken_q;
 wire [31:0] alu_pick =
     (alu_calc & {32{fsel[0]}}) |
     (shift_out & {32{fsel[1] | fsel[5]}}) |
     ({31'b0,cmp_sar} & {32{fsel[2]}}) |
     ({31'b0,cmp_ar} & {32{fsel[3]}}) |
     ((a^rhs) & {32{fsel[4]}}) |
     ((a|rhs) & {32{fsel[6]}}) |
     ((a&rhs) & {32{fsel[7]}});
 wire branch_pick=(fsel[0]&equal_ab)|(fsel[1]&!equal_ab)|
                  (fsel[4]&cmp_sab)|(fsel[5]&!cmp_sab)|
                  (fsel[6]&cmp_ab)|(fsel[7]&!cmp_ab);
 always @(posedge clk) begin
   alu_pick_q<=alu_pick;
   branch_taken_q<=branch_pick;
 end
 always @* begin
   result=0; nextpc=pc_next4; addr=0; storedata=0; mask=0;
   write_rd=0; mem_op=0; bad=0; taken=0;
   (* parallel_case *) case(1'b1)
   op_lui: begin write_rd=1; result=ui; end
   op_auipc: begin write_rd=1; result=pc_target; end
   op_jal: begin write_rd=1; result=pc_next4; nextpc=pc_target; end
   op_jalr: begin write_rd=1; result=pc_next4; nextpc=address_calc&32'hfffffffe; if(!fsel[0]) bad=1; end
   op_branch: begin
       if(!(fsel[0]|fsel[1]|fsel[4]|fsel[5]|fsel[6]|fsel[7])) bad=1;
       if(branch_taken_q) nextpc=pc_target;
   end
   op_imm,op_reg: begin
      write_rd=1;
      result=alu_pick_q;
      if(!opalu_ok) bad=1;
   end
   op_load,op_store: begin mem_op=1; end
   default:bad=1;
   endcase
   if(nextpc[1:0]!=0) bad=1;
 end
 reg [3:0] prep_mask, prep_mask_q;
 reg prep_bad, prep_bad_q;
 wire [1:0] prep_low = a[1:0] + addr_imm_q[1:0];
 reg [1:0] prep_low_q;
 reg [31:0] store_shift_q;
 always @* begin
   prep_mask=0; prep_bad=0;
   case (1'b1)
     fsel[0]: if(op_store) prep_mask=4'b0001<<prep_low;
     fsel[1]: begin if(prep_low[0]) prep_bad=1; if(op_store) prep_mask=4'b0011<<prep_low; end
     fsel[2]: begin if(prep_low!=0) prep_bad=1; if(op_store) prep_mask=4'b1111; end
     fsel[4]: if(!op_load) prep_bad=1;
     fsel[5]: if(!op_load || prep_low[0]) prep_bad=1;
     default: prep_bad=1;
   endcase
 end
 reg [1:0] byte_off;
 reg [31:0] shifted;
 always @(posedge clk) shifted<=load_word>>(8*byte_off);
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
 reg early_write_ok;
 wire [1:0] jalr_low = a[1:0]+addr_imm_q[1:0];
 wire opalu_ok = (!op_reg || fzero || (fsub && (fsel[0] || fsel[5]))) &&
                 !(fsel[1] && !fzero) && !(fsel[5] && !fzero && !fsub);
 // Same legal write selection as EXEC, evaluated while arithmetic chunks
 // are produced; the only alignment checks relevant to register writes
 // are JAL/JALR low bits (the PC invariant is word alignment).
 reg static_bad_q, direct_write_q, jalr_valid_q;
 // Decode static legality directly from the held instruction, before the
 // datapath. The only dynamic legality inputs are JALR low bits and branch
 // target alignment IF the branch was taken, checked in the existing stage.
 function static_bad(input [31:0] x);
 reg [6:0] opc, f7d; reg [2:0] f3d; reg al_ok;
 begin
   opc=x[6:0];f3d=x[14:12];f7d=x[31:25];
   al_ok=(opc!=7'h33 || f7d==0 || (f7d==7'h20 && (f3d==0 || f3d==5))) &&
         !(f3d==1 && f7d!=0) && !(f3d==5 && f7d!=0 && f7d!=7'h20);
   case(opc)
     7'h37,7'h17,7'h03,7'h23:static_bad=0;
     7'h6f:static_bad=x[21];
     7'h67:static_bad=f3d!=0;
     7'h13,7'h33:static_bad=!al_ok;
     7'h63:static_bad=(f3d==2 || f3d==3);
     default:static_bad=1;
   endcase
 end
 endfunction
 wire early_eligible = direct_write_q || (jalr_valid_q && !jalr_low[1]);
 genvar dest;
 generate for(dest=1;dest<32;dest=dest+1) begin: RF_DEST
   always @(posedge clk) if(wr_sel_q[dest]) regs[dest]<=result_q;
 end endgenerate
 always @(posedge clk) begin
   if(reset) wr_sel_q<=0;
   else begin
     wr_sel_q<=0;
     if((state==EXEC && early_write_ok) || (state==LOAD_PREP && op_load)) wr_sel_q<=rd_mask_q;
   end
 end
 always @(posedge clk) begin
   if(reset) rf_valid<=0;
   else rf_valid<=rf_valid|{wr_sel_q,1'b0};
 end
 wire [31:0] bank_or_a=bank_a[0]|bank_a[1]|bank_a[2]|bank_a[3];
 wire [31:0] bank_or_b=bank_b[0]|bank_b[1]|bank_b[2]|bank_b[3];
 always @(posedge clk) begin
   for(bank_idx=0;bank_idx<4;bank_idx=bank_idx+1) begin
     bank_a[bank_idx]<=masked_bank({r1_sel_q,1'b0},bank_idx[1:0]);
     bank_b[bank_idx]<=masked_bank({r2_sel_q,1'b0},bank_idx[1:0]);
   end
   ra<=bank_or_a; rb<=bank_or_b;
   rhs_q<=op_reg?bank_or_b:ii;
   bx_q<=op_reg?(bank_or_b ^ {32{sub_q}}):ii;
 end
 // Data-only stage registers settle before the existing commit/valid gates.
 // Eliminate multi-state D feedback muxes without changing external protocol.
 always @(posedge clk) begin
   mem_addr_q<=address_calc;
   byte_off<=prep_low_q;
   result_q<=op_load?load_result:result;
   pc_q<=nextpc;
   write_q<=write_rd;
   bad_q<=bad_pre_q | (op_branch & branch_taken_q & (|pc_imm_q[1:0]));
 end
 integer chunk_finish;
 always @(posedge clk) begin
       early_write_ok<=early_eligible;
       prep_mask_q<=prep_mask; prep_bad_q<=prep_bad; prep_low_q<=prep_low;
       if(fsel[1]) shift_mid<=a<<rhs[1:0];
       else if(fsub) shift_mid<=$signed(a)>>>rhs[1:0];
       else shift_mid<=a>>rhs[1:0];
       for(chunk=0;chunk<8;chunk=chunk+1) begin
         a0[chunk]<={1'b0,a[chunk*4+:4]}+{1'b0,addr_imm_q[chunk*4+:4]};
         p0[chunk]<={1'b0,pc[chunk*4+:4]}+{1'b0,pc_imm_q[chunk*4+:4]};
         n0[chunk]<={1'b0,pc[chunk*4+:4]}+(chunk==0?5'd4:5'd0);
         u0[chunk]<={1'b0,a[chunk*4+:4]}+{1'b0,bx[chunk*4+:4]};
         a_prop[chunk]<=&(a[chunk*4+:4]^addr_imm_q[chunk*4+:4]);
         p_prop[chunk]<=&(pc[chunk*4+:4]^pc_imm_q[chunk*4+:4]);
         n_prop[chunk]<=&(pc[chunk*4+:4]^(chunk==0?4'd4:4'd0));
         u_prop[chunk]<=&(a[chunk*4+:4]^bx[chunk*4+:4]);
         less_ab[chunk]<=a[chunk*4+:4]<b[chunk*4+:4];
         eq_ab[chunk]<=a[chunk*4+:4]==b[chunk*4+:4];
         less_ar[chunk]<=a[chunk*4+:4]<rhs[chunk*4+:4];
         eq_ar[chunk]<=a[chunk*4+:4]==rhs[chunk*4+:4];
       end
       
     
 end
 always @(posedge clk) begin
       store_shift_q<=b<<(8*prep_low_q);
       ac<=prefix_carry(ag,a_prop,1'b0);
       pc_c<=prefix_carry(pg,p_prop,1'b0);
       nc<=prefix_carry(ng,n_prop,1'b0);
       uc<=prefix_carry(ug,u_prop,sub_q);
       equal_ab<=&eq_ab;
       cmp_ab<=less_group(less_ab,eq_ab);
       cmp_ar<=less_group(less_ar,eq_ar);
       cmp_sab<=a[31]!=b[31] ? a[31] : less_group(less_ab,eq_ab);
       cmp_sar<=a[31]!=rhs[31] ? a[31] : less_group(less_ar,eq_ar);
       if(fsel[1]) shift_mid2<=shift_mid<<{rhs[3:2],2'b00};
       else if(fsub) shift_mid2<=$signed(shift_mid)>>>{rhs[3:2],2'b00};
       else shift_mid2<=shift_mid>>{rhs[3:2],2'b00};
     
 end
 always @(posedge clk) begin
       if(fsel[1]) shift_out<=shift_mid2<<{rhs[4],4'b0000};
       else if(fsub) shift_out<=$signed(shift_mid2)>>>{rhs[4],4'b0000};
       else shift_out<=shift_mid2>>{rhs[4],4'b0000};
       for(chunk_finish=0;chunk_finish<8;chunk_finish=chunk_finish+1) begin
         address_calc[chunk_finish*4+:4]<=a0[chunk_finish][3:0]+ac[chunk_finish];
         pc_target[chunk_finish*4+:4]<=p0[chunk_finish][3:0]+pc_c[chunk_finish];
         pc_next4[chunk_finish*4+:4]<=n0[chunk_finish][3:0]+nc[chunk_finish];
         alu_calc[chunk_finish*4+:4]<=u0[chunk_finish][3:0]+uc[chunk_finish];
       end
     
 end
 reg bad_pre_q;
 wire early_bad = static_bad_q | (op_jalr && jalr_low[1]);
 always @(posedge clk) bad_pre_q<=early_bad;
 // Only externally meaningful state and register validity are reset.
 // Data pipeline registers may update on the reset edge; no value can
 // become observable until the new transaction rewrites the stage.
 always @(posedge clk) begin
   case(state)
     FETCH: if(instr_valid) ir<=instr;
     DECODE: begin
       static_bad_q<=static_bad(ir);
       direct_write_q<=!static_bad(ir) && ((ir[6:0]==7'h37)||(ir[6:0]==7'h17)||(ir[6:0]==7'h6f)||(ir[6:0]==7'h13)||(ir[6:0]==7'h33));
       jalr_valid_q<=(ir[6:0]==7'h67) && (ir[14:12]==0);
       rd_mask_q<=ir[11:7]==0 ? 31'd0 : (32'b1<<ir[11:7])>>1;
       r1_sel_q<=((32'b1<<ir[19:15]) & {rf_valid[31:1],1'b0})>>1;
       r2_sel_q<=((32'b1<<ir[24:20]) & {rf_valid[31:1],1'b0})>>1;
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
op_imm <= ir[6:0]==7'h13;
op_reg <= ir[6:0]==7'h33;
op_load <= ir[6:0]==7'h03;
op_store <= ir[6:0]==7'h23;
fsel<=8'b1<<ir[14:12]; fzero<=ir[31:25]==0; fsub<=ir[31:25]==7'h20;
       
     end
     MEM: if(mem_ready) load_word<=mem_rdata;
     default: begin end
   endcase
 end
 // Encode synchronous reset once in each one-hot next-value select.
 // All outputs retain original edge behavior, including inactive bus payload.
 (* keep = "true" *) wire pc_commit_sel = !reset && state==COMMIT && !bad_q;
 (* keep = "true" *) wire pc_wb_sel = !reset && state==WB;
 (* keep = "true" *) wire pc_hold_sel = !reset && !(state==COMMIT && !bad_q) && state!=WB;
 (* keep = "true" *) wire mem_write_sel = !reset && state==MEM_PREP && !prep_bad_q;
 (* keep = "true" *) wire mem_hold_sel = !reset && !(state==MEM_PREP && !prep_bad_q);
 always @(posedge clk) begin
   pc <= (pc & {32{pc_hold_sel}}) | (pc_q & {32{pc_commit_sel}}) | (pc_next4 & {32{pc_wb_sel}});
   mem_addr <= (mem_addr & {32{mem_hold_sel}}) | ({mem_addr_q[31:2],2'b0} & {32{mem_write_sel}});
   mem_wdata <= (mem_wdata & {32{mem_hold_sel}}) | (store_shift_q & {32{mem_write_sel}});
   mem_wstrb <= (mem_wstrb & {4{mem_hold_sel}}) | (prep_mask_q & {4{mem_write_sel}});
 end
 always @(posedge clk) begin
   if(reset) begin
     state<=FETCH; mem_valid<=0; retired<=0; fault<=0;
   end else begin
     retired<=0;
     case(state)
       FETCH: if(instr_valid) state<=DECODE;
       DECODE: state<=READ;
       READ: state<=READ2;
       READ2: state<=CALC0;
       CALC0: state<=CALC_PREFIX;
       CALC_PREFIX: state<=CALC1;
       CALC1: state<=ALU_PICK;
       ALU_PICK: state<=EXEC;
       EXEC: if(mem_op) state<=MEM_PREP; else state<=COMMIT;
       MEM_PREP: if(prep_bad_q) begin state<=FAULT; fault<=1; end
                 else begin mem_valid<=1; state<=MEM; end
       COMMIT: if(bad_q) begin state<=FAULT; fault<=1; end
               else begin retired<=1; state<=FETCH; end
       MEM: if(mem_ready) begin mem_valid<=0; state<=op_load ? LOAD_ALIGN : WB; end
       LOAD_ALIGN: state<=LOAD_PREP;
       LOAD_PREP: state<=WB;
       WB: begin retired<=1; state<=FETCH; end
       default: begin state<=FAULT; fault<=1; mem_valid<=0; end
     endcase
   end
 end
endmodule
