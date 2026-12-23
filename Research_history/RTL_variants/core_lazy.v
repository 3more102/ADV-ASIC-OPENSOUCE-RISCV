// Independently authored educational RV32I datapath; no privileged CSRs or interrupts.
// An instruction is accepted in FETCH; memory uses a single aligned-word ready/valid bus.
module riscv_core #(parameter PIPE=0)(
 input wire clk, reset, instr_valid, input wire [31:0] instr,
 output wire instr_ready, output reg [31:0] pc,
 output reg mem_valid, output reg [31:0] mem_addr, mem_wdata,
 output reg [3:0] mem_wstrb, input wire mem_ready, input wire [31:0] mem_rdata,
 output reg retired, fault);
 localparam FETCH=0, READ=1, EXEC=2, MEM=3, WB=4, FAULT=5;
 reg [2:0] state;
 reg [31:0] ir, ra, rb, load_word;
 reg [31:0] regs [0:31];
 reg [31:0] rf_valid;
 function [31:0] read_rf;
 input [4:0] index;
 begin read_rf=(index!=0 && rf_valid[index])?regs[index]:32'b0; end
 endfunction
 wire [4:0] rs1=ir[19:15], rs2=ir[24:20], rd=ir[11:7];
 wire [6:0] op=ir[6:0], f7=ir[31:25];
 wire [2:0] f3=ir[14:12];
 wire [31:0] a=PIPE?ra: read_rf(rs1);
 wire [31:0] b=PIPE?rb: read_rf(rs2);
 wire [31:0] ii={{20{ir[31]}},ir[31:20]},
  si={{20{ir[31]}},ir[31:25],ir[11:7]},
  bi={{19{ir[31]}},ir[31],ir[7],ir[30:25],ir[11:8],1'b0},
  ui={ir[31:12],12'b0},
  ji={{11{ir[31]}},ir[31],ir[19:12],ir[20],ir[30:21],1'b0};
 // Common arithmetic operator, minimizing duplicated add/sub logic.
 wire [31:0] rhs=op==7'h33 ? b:ii;
 wire is_sub=op==7'h33 && f3==0 && f7==7'h20;
 wire [31:0] addval=a+(rhs ^ {32{is_sub}})+is_sub;
 reg [31:0] result, nextpc, addr, storedata;
 reg [3:0] mask;
 reg write_rd, mem_op, bad, taken;
 assign instr_ready=state==FETCH;
 always @* begin
   result=0; nextpc=pc+4; addr=0; storedata=0; mask=0;
   write_rd=0; mem_op=0; bad=0; taken=0;
   case(op)
   7'h37: begin write_rd=1; result=ui; end
   7'h17: begin write_rd=1; result=pc+ui; end
   7'h6f: begin write_rd=1; result=pc+4; nextpc=pc+ji; end
   7'h67: begin write_rd=1; result=pc+4; nextpc=(a+ii)&32'hfffffffe; if(f3!=0) bad=1; end
   7'h63: begin
       case(f3)
       0:taken=(a==b); 1:taken=(a!=b);
       4:taken=($signed(a)<$signed(b)); 5:taken=($signed(a)>=$signed(b));
       6:taken=a<b; 7:taken=a>=b; default:bad=1;
       endcase
       if(taken) nextpc=pc+bi;
   end
   7'h13,7'h33: begin
     write_rd=1;
     if(op==7'h33 && !(f7==0 || (f7==7'h20 && (f3==0 || f3==5)))) bad=1;
     case(f3)
       0:result=addval;
       1:begin result=a<<rhs[4:0]; if(f7!=0) bad=1; end
       2:result={31'b0,$signed(a)<$signed(rhs)};
       3:result={31'b0,a<rhs};
       4:result=a^rhs;
       5:begin
         if(f7==7'h20) result=$signed(a)>>>rhs[4:0]; else result=a>>rhs[4:0];
         if(f7!=0 && f7!=7'h20) bad=1;
       end
       6:result=a|rhs;
       7:result=a&rhs;
     endcase
   end
   7'h03,7'h23: begin
     mem_op=1; addr=a+(op==7'h03 ? ii:si);
     case(f3)
     0: begin if(op==7'h23) mask=4'b0001<<addr[1:0]; end
     1: begin if(addr[0]) bad=1; if(op==7'h23) mask=4'b0011<<addr[1:0]; end
     2: begin if(addr[1:0]!=0) bad=1; if(op==7'h23) mask=4'b1111; end
     4: if(op!=7'h03) bad=1;
     5: if(op!=7'h03 || addr[0]) bad=1;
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
   case(f3)
   0:load_result={{24{shifted[7]}},shifted[7:0]};
   1:load_result={{16{shifted[15]}},shifted[15:0]};
   2:load_result=shifted;
   4:load_result={24'b0,shifted[7:0]};
   5:load_result={16'b0,shifted[15:0]};
   default:load_result=0;
   endcase
 end
 wire rf_we = !reset && ((state==EXEC && !bad && !mem_op && write_rd && rd!=0) || (state==WB && op==7'h03 && rd!=0));
 wire [31:0] rf_wd = state==WB ? load_result : result;
 always @(posedge clk) if(rf_we) regs[rd]<=rf_wd;
 always @(posedge clk) begin
   if(reset) rf_valid<=0;
   else if(rf_we) rf_valid[rd]<=1'b1;
 end

 integer i;
 always @(posedge clk) begin
   if(reset) begin
     state<=FETCH; pc<=0; ir<=0; ra<=0; rb<=0; mem_valid<=0;
     mem_addr<=0; mem_wdata<=0; mem_wstrb<=0; load_word<=0;
     byte_off<=0; retired<=0; fault<=0;
     
   end else begin
     retired<=0;
     case(state)
     FETCH: if(instr_valid) begin
       ir<=instr;
       if(PIPE==2) begin
         ra<=read_rf(instr[19:15]);
         rb<=read_rf(instr[24:20]);
       end
       state<=(PIPE==1)?READ:EXEC;
     end
     READ: begin ra<=read_rf(rs1); rb<=read_rf(rs2); state<=EXEC; end
     EXEC: begin
       if(bad) begin state<=FAULT; fault<=1; end
       else if(mem_op) begin
         mem_valid<=1; mem_addr<={addr[31:2],2'b0}; mem_wdata<=storedata;
         mem_wstrb<=mask; byte_off<=addr[1:0]; state<=MEM;
       end else begin
         
         pc<=nextpc; retired<=1; state<=FETCH;
       end
     end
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
