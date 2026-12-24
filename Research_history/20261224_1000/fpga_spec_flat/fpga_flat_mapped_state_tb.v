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
 wire [31:0] actual_rf [0:31];
 assign actual_rf[0]=32'b0;
 assign actual_rf[1]=dut.\u.rf_valid [1] ? dut.\u.regs[1]  : 32'b0;
 assign actual_rf[2]=dut.\u.rf_valid [2] ? dut.\u.regs[2]  : 32'b0;
 assign actual_rf[3]=dut.\u.rf_valid [3] ? dut.\u.regs[3]  : 32'b0;
 assign actual_rf[4]=dut.\u.rf_valid [4] ? dut.\u.regs[4]  : 32'b0;
 assign actual_rf[5]=dut.\u.rf_valid [5] ? dut.\u.regs[5]  : 32'b0;
 assign actual_rf[6]=dut.\u.rf_valid [6] ? dut.\u.regs[6]  : 32'b0;
 assign actual_rf[7]=dut.\u.rf_valid [7] ? dut.\u.regs[7]  : 32'b0;
 assign actual_rf[8]=dut.\u.rf_valid [8] ? dut.\u.regs[8]  : 32'b0;
 assign actual_rf[9]=dut.\u.rf_valid [9] ? dut.\u.regs[9]  : 32'b0;
 assign actual_rf[10]=dut.\u.rf_valid [10] ? dut.\u.regs[10]  : 32'b0;
 assign actual_rf[11]=dut.\u.rf_valid [11] ? dut.\u.regs[11]  : 32'b0;
 assign actual_rf[12]=dut.\u.rf_valid [12] ? dut.\u.regs[12]  : 32'b0;
 assign actual_rf[13]=dut.\u.rf_valid [13] ? dut.\u.regs[13]  : 32'b0;
 assign actual_rf[14]=dut.\u.rf_valid [14] ? dut.\u.regs[14]  : 32'b0;
 assign actual_rf[15]=dut.\u.rf_valid [15] ? dut.\u.regs[15]  : 32'b0;
 assign actual_rf[16]=dut.\u.rf_valid [16] ? dut.\u.regs[16]  : 32'b0;
 assign actual_rf[17]=dut.\u.rf_valid [17] ? dut.\u.regs[17]  : 32'b0;
 assign actual_rf[18]=dut.\u.rf_valid [18] ? dut.\u.regs[18]  : 32'b0;
 assign actual_rf[19]=dut.\u.rf_valid [19] ? dut.\u.regs[19]  : 32'b0;
 assign actual_rf[20]=dut.\u.rf_valid [20] ? dut.\u.regs[20]  : 32'b0;
 assign actual_rf[21]=dut.\u.rf_valid [21] ? dut.\u.regs[21]  : 32'b0;
 assign actual_rf[22]=dut.\u.rf_valid [22] ? dut.\u.regs[22]  : 32'b0;
 assign actual_rf[23]=dut.\u.rf_valid [23] ? dut.\u.regs[23]  : 32'b0;
 assign actual_rf[24]=dut.\u.rf_valid [24] ? dut.\u.regs[24]  : 32'b0;
 assign actual_rf[25]=dut.\u.rf_valid [25] ? dut.\u.regs[25]  : 32'b0;
 assign actual_rf[26]=dut.\u.rf_valid [26] ? dut.\u.regs[26]  : 32'b0;
 assign actual_rf[27]=dut.\u.rf_valid [27] ? dut.\u.regs[27]  : 32'b0;
 assign actual_rf[28]=dut.\u.rf_valid [28] ? dut.\u.regs[28]  : 32'b0;
 assign actual_rf[29]=dut.\u.rf_valid [29] ? dut.\u.regs[29]  : 32'b0;
 assign actual_rf[30]=dut.\u.rf_valid [30] ? dut.\u.regs[30]  : 32'b0;
 assign actual_rf[31]=dut.\u.rf_valid [31] ? dut.\u.regs[31]  : 32'b0;
 reg [31:0] expected[0:31];
 integer fd,n,i,j,rows=0; reg [31:0] ins,word,kind,addr,mask,wdata,epc,ignored;
 reg seen;
 initial begin
 repeat(4) @(negedge clk); reset=0; repeat(3) @(negedge clk);
 fd=$fopen("vectors.hex","r");
 while(!$feof(fd)) begin
  n=$fscanf(fd,"%h %h %h %h %h %h %h",ins,word,kind,addr,mask,wdata,epc);
  if(n==7) begin
    for(i=0;i<32;i=i+1) n=$fscanf(fd,"%h",expected[i]);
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
    for(i=0;i<32;i=i+1) if(actual_rf[i]!==expected[i]) $fatal(1,"mapped FPGA reg mismatch row=%0d reg=%0d got=%h expected=%h",rows,i,actual_rf[i],expected[i]);
    rows=rows+1;
  end
 end
 din=32'hffffffff; instr_valid=1; @(negedge clk); instr_valid=0; repeat(16) @(negedge clk);
 if(!fault || retired || instr_ready || mem_valid) $fatal(1,"illegal");
 reset=1; repeat(4) @(negedge clk); reset=0; repeat(3) @(negedge clk);
 if(fault || !instr_ready || dout!=0) $fatal(1,"reset");
 $display("PASS FPGA wrapper PIPE=%0d retired=%0d register_values_checked=%0d",PIPE,rows,rows*32);
 $finish;
 end
endmodule
