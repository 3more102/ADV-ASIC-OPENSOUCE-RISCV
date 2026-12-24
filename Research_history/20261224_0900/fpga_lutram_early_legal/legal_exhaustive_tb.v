module tb;
reg clk=0,reset=0,instr_valid=0,mem_ready=0;
reg [31:0] instr=0,mem_rdata=0;
wire instr_ready,mem_valid,retired,fault;
wire [31:0] pc,mem_addr,mem_wdata;wire [3:0] mem_wstrb;
riscv_core #(.PIPE(2)) dut(.*);
integer op,f3,f7,n=0;reg expected;
initial begin
 for(op=0;op<128;op=op+1)for(f3=0;f3<8;f3=f3+1)for(f7=0;f7<128;f7=f7+1)begin
   instr=({25'b0,f7[6:0]}<<25)|({29'b0,f3[2:0]}<<12)|op[6:0];
   expected=1;
   if(op==7'h37||op==7'h17||op==7'h6f||op==7'h03||op==7'h23)expected=0;
   else if(op==7'h67)expected=(f3!=0);
   else if(op==7'h63)expected=!(f3==0||f3==1||f3==4||f3==5||f3==6||f3==7);
   else if(op==7'h13||op==7'h33)begin
      expected=0;
      if(op==7'h33 && !(f7==0 || (f7==32 && (f3==0||f3==5))))expected=1;
      if(f3==1 && f7!=0)expected=1;
      if(f3==5 && !(f7==0||f7==32))expected=1;
   end
   if(dut.static_illegal(instr)!==expected)$fatal(1,"mismatch op=%h f3=%d f7=%h",op,f3,f7);
   n=n+1;
 end
 $display("PASS %0d static opcode/funct3/funct7 cases; dynamic alignment separately checked",n);
 $finish;
end
endmodule
