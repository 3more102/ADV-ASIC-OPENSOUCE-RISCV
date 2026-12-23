module tb;
 parameter PIPE=0;
 reg clk=0; always #5 clk=~clk;
 reg reset=1,instr_valid=0,mem_ready=0;
 reg [31:0] instr=0,mem_rdata=0;
 wire instr_ready,mem_valid,retired,fault;
 wire [31:0] pc,mem_addr,mem_wdata; wire [3:0] mem_wstrb;
 riscv_core #(.PIPE(PIPE)) dut(.*);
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
     for(i=0;i<32;i=i+1) if(dut.read_rf(i[4:0])!==expected[i]) $fatal(1,"row %0d instr %h reg %0d got %h expected %h",rows,instr,i,dut.read_rf(i[4:0]),expected[i]);
     total=total+cycles-start; rows=rows+1;
   end
 end
 // Illegal instruction halts, and reset clears fault.
 instr=32'hffffffff; instr_valid=1; @(negedge clk); instr_valid=0;
 repeat(12) @(negedge clk); if(!fault || retired || instr_ready || mem_valid) $fatal(1,"illegal control");
 reset=1; @(negedge clk); reset=0; if(fault || !instr_ready || pc!=0) $fatal(1,"reset control");
 $display("PASS PIPE=%0d retired=%0d checked_register_values=%0d total_cycles=%0d",PIPE,rows,rows*32,total);
 $finish;
 end
 always @(posedge clk) cycles=cycles+1;
endmodule
