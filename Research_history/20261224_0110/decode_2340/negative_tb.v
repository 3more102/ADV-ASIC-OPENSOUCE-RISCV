module tb;
 parameter PIPE=0;
 reg clk=0; always #5 clk=~clk;
 reg reset=1,instr_valid=0,mem_ready=0;reg [31:0] instr=0,mem_rdata=32'hffffffff;
 wire instr_ready,mem_valid,retired,fault;wire [31:0] pc,mem_addr,mem_wdata;wire [3:0] mem_wstrb;
 riscv_core #(.PIPE(PIPE)) dut(.*);
 integer k,n=0;
 task rst; begin
  reset=1; instr_valid=0;mem_ready=0;repeat(2) @(negedge clk);reset=0;
  if(!instr_ready||fault||mem_valid||pc!=0) $fatal(1,"reset");
 end endtask
 task issue(input [31:0] ins);
 begin
 if(!instr_ready) $fatal(1,"ready"); instr=ins;instr_valid=1;@(negedge clk);instr_valid=0;
 end endtask
 task reject(input [31:0] ins);begin
 rst; issue(ins); repeat(12) begin @(negedge clk); if(mem_valid || retired || pc!=0) $fatal(1,"illegal issued side effect"); end
 if(!fault || mem_valid || retired || instr_ready || pc!=0) $fatal(1,"not rejected %h",ins);n=n+1;
 end endtask
 initial begin
 reject(32'hffffffff);
 reject(32'h02001093); // illegal SLLI high bits
 reject(32'h020000b3); // M extension excluded
 reject(32'h0020006f); // misaligned JAL target +2
 reject(32'h00102083); // LW x1,1(x0)
 reject(32'h001010a3); // SH at odd address
 reject(32'h00003083); // invalid load f3 3
 reject(32'h00003023); // invalid store f3 3
 reject(32'h00002063); // invalid branch f3 2
 reject(32'h00001067); // invalid JALR f3
 rst; issue(32'h00002083); // LW x1,0(x0)
 for(k=0;k<12&&!mem_valid;k=k+1) @(negedge clk);
 if(!mem_valid) $fatal(1,"memory not requested");
 repeat(4) begin @(negedge clk); if(!mem_valid||retired||fault||mem_addr!=0||mem_wstrb!=0) $fatal(1,"stalled bus");end
 rst; // cancel pending memory transaction
 issue(32'h00002023); // SW x0,0(x0)
 for(k=0;k<12&&!mem_valid;k=k+1) @(negedge clk);
 if(!mem_valid || mem_wdata!=0 || mem_wstrb!=15) $fatal(1,"x0");
 mem_ready=1;@(negedge clk);mem_ready=0;repeat(4) @(negedge clk);
 if(!instr_ready || pc!=4 || fault || mem_valid) $fatal(1,"after reset");
 $display("PASS PIPE=%0d %0d illegal/misaligned cases plus stalled-memory/reset",PIPE,n);
 $finish;
 end
endmodule
