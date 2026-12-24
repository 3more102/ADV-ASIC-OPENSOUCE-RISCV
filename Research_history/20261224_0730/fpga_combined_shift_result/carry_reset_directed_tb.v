module tb;
 reg clk=0,reset=1,instr_valid=0,mem_ready=1;
 reg [31:0] instr=0,mem_rdata=32'h13579bdf;
 wire instr_ready,mem_valid,retired,fault;wire [31:0] pc,mem_addr,mem_wdata;wire [3:0] mem_wstrb;
 riscv_core #(.PIPE(2)) dut(.*);
 always #5 clk=~clk;
 integer typ,k,j,n=0;
 task issue(input [31:0] ins);begin
   if(!instr_ready) $fatal(1,"ready");
   instr=ins;instr_valid=1;@(negedge clk);instr_valid=0;
 end endtask
 task reset_now;begin
   reset=1;instr_valid=0;@(negedge clk);reset=0;
   if(!instr_ready||retired||fault||mem_valid||pc!==0||dut.rf_valid!==0) $fatal(1,"reset outputs");
   for(j=0;j<32;j=j+1)if(dut.read_rf(j[4:0])!==0)$fatal(1,"post reset register");
 end endtask
 initial begin
   repeat(2)@(negedge clk);
   for(typ=0;typ<2;typ=typ+1)for(k=0;k<16;k=k+1)begin
     reset_now(); issue(typ==0?32'h00700093:32'h00002083);
     repeat(k) @(negedge clk);
     reset_now();
     issue(32'h00308113); // ADDI x2,x1,3; x1 must read zero following reset
     for(j=0;j<20&&!retired;j=j+1)@(negedge clk);
     if(!retired||fault||mem_valid||pc!==4||dut.read_rf(2)!==3||dut.read_rf(1)!==0)$fatal(1,"stale pipeline write at type %0d delay %0d",typ,k);
     n=n+1;
   end
   $display("PASS %0d directed reset interruptions at all ALU/load pipeline phases",n);$finish;
 end
endmodule
