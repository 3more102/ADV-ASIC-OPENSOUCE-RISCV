module tb;
 parameter PIPE=0;
 reg clk=0; always #5 clk=~clk;
 reg reset=1,instr_valid=0,mem_ready=0;
 reg [31:0] din=0; reg [1:0] select=0;
 wire instr_ready,mem_valid,retired,fault; wire [31:0] dout; wire [3:0] mem_wstrb;
 `ifdef MAPPED
 top dut(.*);
 `else
 top #(.PIPE(PIPE)) dut(.*);
 `endif
 integer fd,n,i,j,rows=0; reg [31:0] ins,word,kind,addr,mask,wdata,epc,ignored;
 reg seen;
 initial begin
 repeat(4) @(negedge clk); reset=0; repeat(3) @(negedge clk);
 fd=$fopen("vectors.hex","r");
 while(!$feof(fd)) begin
  n=$fscanf(fd,"%h %h %h %h %h %h %h",ins,word,kind,addr,mask,wdata,epc);
  if(n==7) begin
    for(i=0;i<32;i=i+1) n=$fscanf(fd,"%h",ignored);
    if(!instr_ready) $fatal(1,"not ready %0d",rows);
    din=ins; instr_valid=1; seen=0;
    @(negedge clk); instr_valid=0;
    for(j=0;j<25 && !retired;j=j+1) begin
      if(fault) $fatal(1,"fault %0d",rows);
      if(mem_valid && !seen) begin
        seen=1;
        if(kind==0 || mem_wstrb!==mask[3:0]) $fatal(1,"mask %0d",rows);
        select=1; @(negedge clk);
        if(dout!==addr) $fatal(1,"address %0d %h %h",rows,dout,addr);
        select=2; @(negedge clk);
        if(kind==2 && dout!==wdata) $fatal(1,"wdata %0d %h %h",rows,dout,wdata);
        din=word; mem_ready=1; @(negedge clk); mem_ready=0; select=0;
      end
      @(negedge clk);
    end
    if(!retired || fault || (seen!=(kind!=0))) $fatal(1,"retired %0d",rows);
    select=0; @(negedge clk); if(dout!==epc) $fatal(1,"pc %0d %h %h",rows,dout,epc);
    rows=rows+1;
  end
 end
 din=32'hffffffff; instr_valid=1; @(negedge clk); instr_valid=0; repeat(16) @(negedge clk);
 if(!fault || retired || instr_ready || mem_valid) $fatal(1,"illegal");
 reset=1; repeat(4) @(negedge clk); reset=0; repeat(3) @(negedge clk);
 if(fault || !instr_ready || dout!=0) $fatal(1,"reset");
 $display("PASS FPGA wrapper PIPE=%0d retired=%0d signature_registers=32",PIPE,rows);
 $finish;
 end
endmodule
