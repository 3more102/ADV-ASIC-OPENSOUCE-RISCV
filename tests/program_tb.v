module tb;
 parameter PIPE=0;
 reg clk=0; always #5 clk=~clk;
 reg reset=1, instr_valid=0, mem_ready=0; reg [31:0] instr=0,mem_rdata=0;
 wire instr_ready,mem_valid,retired,fault; wire [31:0] pc,mem_addr,mem_wdata; wire [3:0] mem_wstrb;
 `ifdef MAPPED
 riscv_core dut(.*);
 `else
 riscv_core #(.PIPE(PIPE)) dut(.*);
 `endif
 reg [31:0] rom[0:63], ram[0:127];
 integer i,j,ret=0,cycles=0,first=-1,oldfib=0,newfib=1,x;
 initial begin
  $readmemh("program.hex",rom);
  for(i=0;i<128;i=i+1) ram[i]=0;
  repeat(3) @(negedge clk); reset=0;
  while(!fault && cycles<5000) begin
    instr_valid=instr_ready;
    if(instr_ready) begin
      if(pc>=256) $fatal(1,"PC off program"); instr=rom[pc>>2];
    end
    mem_ready=0;
    if(mem_valid) begin
      if(mem_addr>=512 || mem_addr[1:0]!=0) $fatal(1,"bad memory address");
      mem_rdata=ram[mem_addr>>2]; mem_ready=1;
      for(i=0;i<4;i=i+1) if(mem_wstrb[i]) ram[mem_addr>>2][8*i+:8]=mem_wdata[8*i+:8];
    end
    @(negedge clk);
    if(retired) ret=ret+1;
    cycles=cycles+1;
  end
  if(!fault || mem_valid) $fatal(1,"timeout");
  for(j=0;j<16;j=j+1) begin
    if(ram[64+j]!==oldfib) $fatal(1,"fib %0d %h %h",j,ram[64+j],oldfib);
    x=oldfib+newfib;oldfib=newfib;newfib=x;
  end
  if(ram[0]!==32'd1596 || ram[2]!==32'hffffffff || ram[3]!==32'h000000ff)
    $fatal(1,"wrong signature %0d %h %h",ram[0],ram[2],ram[3]);
  $display("PASS fetched program PIPE=%0d retired=%0d cycles=%0d sum=%0d data=16 fib values",PIPE,ret,cycles,ram[0]);
  $finish;
 end
endmodule
