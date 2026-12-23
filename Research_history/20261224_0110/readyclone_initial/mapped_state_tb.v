module tb;
 parameter PIPE=0;
 reg clk=0; always #5 clk=~clk;
 reg reset=1,instr_valid=0,mem_ready=0;
 reg [31:0] instr=0,mem_rdata=0;
 wire instr_ready,mem_valid,retired,fault;
 wire [31:0] pc,mem_addr,mem_wdata; wire [3:0] mem_wstrb;
 riscv_core dut(.*);
 wire [31:0] actual_rf [0:31];
 assign actual_rf[0]=32'b0;
 assign actual_rf[1]=dut.rf_valid[1] ? dut.\regs[1]  : 32'b0;
 assign actual_rf[2]=dut.rf_valid[2] ? dut.\regs[2]  : 32'b0;
 assign actual_rf[3]=dut.rf_valid[3] ? dut.\regs[3]  : 32'b0;
 assign actual_rf[4]=dut.rf_valid[4] ? dut.\regs[4]  : 32'b0;
 assign actual_rf[5]=dut.rf_valid[5] ? dut.\regs[5]  : 32'b0;
 assign actual_rf[6]=dut.rf_valid[6] ? dut.\regs[6]  : 32'b0;
 assign actual_rf[7]=dut.rf_valid[7] ? dut.\regs[7]  : 32'b0;
 assign actual_rf[8]=dut.rf_valid[8] ? dut.\regs[8]  : 32'b0;
 assign actual_rf[9]=dut.rf_valid[9] ? dut.\regs[9]  : 32'b0;
 assign actual_rf[10]=dut.rf_valid[10] ? dut.\regs[10]  : 32'b0;
 assign actual_rf[11]=dut.rf_valid[11] ? dut.\regs[11]  : 32'b0;
 assign actual_rf[12]=dut.rf_valid[12] ? dut.\regs[12]  : 32'b0;
 assign actual_rf[13]=dut.rf_valid[13] ? dut.\regs[13]  : 32'b0;
 assign actual_rf[14]=dut.rf_valid[14] ? dut.\regs[14]  : 32'b0;
 assign actual_rf[15]=dut.rf_valid[15] ? dut.\regs[15]  : 32'b0;
 assign actual_rf[16]=dut.rf_valid[16] ? dut.\regs[16]  : 32'b0;
 assign actual_rf[17]=dut.rf_valid[17] ? dut.\regs[17]  : 32'b0;
 assign actual_rf[18]=dut.rf_valid[18] ? dut.\regs[18]  : 32'b0;
 assign actual_rf[19]=dut.rf_valid[19] ? dut.\regs[19]  : 32'b0;
 assign actual_rf[20]=dut.rf_valid[20] ? dut.\regs[20]  : 32'b0;
 assign actual_rf[21]=dut.rf_valid[21] ? dut.\regs[21]  : 32'b0;
 assign actual_rf[22]=dut.rf_valid[22] ? dut.\regs[22]  : 32'b0;
 assign actual_rf[23]=dut.rf_valid[23] ? dut.\regs[23]  : 32'b0;
 assign actual_rf[24]=dut.rf_valid[24] ? dut.\regs[24]  : 32'b0;
 assign actual_rf[25]=dut.rf_valid[25] ? dut.\regs[25]  : 32'b0;
 assign actual_rf[26]=dut.rf_valid[26] ? dut.\regs[26]  : 32'b0;
 assign actual_rf[27]=dut.rf_valid[27] ? dut.\regs[27]  : 32'b0;
 assign actual_rf[28]=dut.rf_valid[28] ? dut.\regs[28]  : 32'b0;
 assign actual_rf[29]=dut.rf_valid[29] ? dut.\regs[29]  : 32'b0;
 assign actual_rf[30]=dut.rf_valid[30] ? dut.\regs[30]  : 32'b0;
 assign actual_rf[31]=dut.rf_valid[31] ? dut.\regs[31]  : 32'b0;

 integer fd,n,i,j,start,cycles=0,mem_seen,rows=0,total=0; reg [31:0] word,kind,addr,mask,wdata,epc;
 reg [31:0] expected[0:31];
 initial begin repeat(2) @(negedge clk); reset=0;
 fd=$fopen("vectors.hex","r");
 while(!$feof(fd)) begin
   n=$fscanf(fd,"%h %h %h %h %h %h %h",instr,word,kind,addr,mask,wdata,epc);
   if(n==7) begin
     for(i=0;i<32;i=i+1) n=$fscanf(fd,"%h",expected[i]);
     if(!instr_ready) $fatal(1,"not ready");
     instr_valid=1; mem_seen=0; start=cycles; mem_rdata=word;
     @(negedge clk); instr_valid=0;
     for(j=0;j<20 && !retired;j=j+1) begin
       if(fault) $fatal(1,"fault row %0d ins=%h",rows,instr);
       if(mem_valid) begin
         if(kind==0 || mem_addr!==addr || mem_wstrb!==mask[3:0] || (kind==2 && mem_wdata!==wdata))
           $fatal(1,"bad bus row %0d addr=%h expected=%h mask=%h expected=%h",rows,mem_addr,addr,mem_wstrb,mask);
         mem_seen=mem_seen+1; mem_ready=mem_seen>=3;
       end else mem_ready=0;
       @(negedge clk);
     end
     mem_ready=0;
     if(!retired || fault || pc!==epc || ((kind!=0)!=(mem_seen>0))) $fatal(1,"bad retire %0d pc %h %h",rows,pc,epc);
     for(i=0;i<32;i=i+1) if(actual_rf[i]!==expected[i]) $fatal(1,"mapped register mismatch row=%0d index=%0d got=%h expected=%h",rows,i,actual_rf[i],expected[i]);
     total=total+cycles-start; rows=rows+1;
   end
 end
 // Illegal instruction halts, and reset clears fault.
 instr=32'hffffffff; instr_valid=1; @(negedge clk); instr_valid=0;
 repeat(12) @(negedge clk); if(!fault || retired || instr_ready || mem_valid) $fatal(1,"illegal control");
 reset=1; @(negedge clk); reset=0; if(fault || !instr_ready || pc!=0) $fatal(1,"reset control");
 $display("PASS PIPE=%0d retired=%0d register_values_checked=%0d total_cycles=%0d",PIPE,rows,rows*32,total);
 $finish;
 end
 always @(posedge clk) cycles=cycles+1;
endmodule
