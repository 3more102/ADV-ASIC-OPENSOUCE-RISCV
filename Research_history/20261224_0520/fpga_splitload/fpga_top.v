// Common pin-reduction adapter; instructions and memory response share a 32-bit bus.
// External interface protocol: accept instruction only when instr_ready,
// then provide read data only when mem_valid; strobe holds for one cycle.
module top #(parameter PIPE=0)(
 input clk, reset, instr_valid, mem_ready,
 input [31:0] din, input [1:0] select,
 output reg [31:0] dout, output instr_ready, mem_valid,
 output [3:0] mem_wstrb, output retired, fault);
 reg [31:0] din_q; reg iv_q,mr_q,reset_q;
 wire [31:0] pc,ma,md;
 always @(posedge clk) begin
   din_q<=din; iv_q<=instr_valid; mr_q<=mem_ready; reset_q<=reset;
   case(select)
   0:dout<=pc;
   1:dout<=ma;
   2:dout<=md;
   default:dout<=0;
   endcase
 end
 riscv_core #(.PIPE(PIPE)) u(
 .clk(clk),.reset(reset_q),.instr_valid(iv_q),.instr(din_q),
 .instr_ready(instr_ready),.pc(pc),.mem_valid(mem_valid),
 .mem_addr(ma),.mem_wdata(md),.mem_wstrb(mem_wstrb),
 .mem_ready(mr_q),.mem_rdata(din_q),.retired(retired),.fault(fault));
endmodule
