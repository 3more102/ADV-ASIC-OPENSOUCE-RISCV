module tb;
reg clk=0,reset=1,iv=0; always #5 clk=~clk;
reg [31:0] instr=0,word=0;
reg ready_g=0, ready_n=0;
wire irg,irn,mg,mn,rg,rn,fg,fn;wire [31:0] pcg,pcn,ag,an,wg,wn;wire [3:0] sg,sn;
gold_core #(.PIPE(2)) g(clk,reset,iv,instr,irg,pcg,mg,ag,wg,sg,ready_g,word,rg,fg);
new_core #(.PIPE(2)) n(clk,reset,iv,instr,irn,pcn,mn,an,wn,sn,ready_n,word,rn,fn);
integer fd,sc,i,j,rows=0,memg,memn,cg,cn,doneg,donen,cycle=0,start,delta_sum=0,stalls;
reg [31:0] kind,addr,mask,wdata,epc,expected[0:31];
always @(posedge clk) cycle=cycle+1;
initial begin
 repeat(2) @(negedge clk); reset=0;fd=$fopen("vectors.hex","r");
 while(!$feof(fd)) begin
  sc=$fscanf(fd,"%h %h %h %h %h %h %h",instr,word,kind,addr,mask,wdata,epc);
  if(sc==7) begin
   for(i=0;i<32;i=i+1) sc=$fscanf(fd,"%h",expected[i]);
   if(!irg||!irn) $fatal(1,"miter not ready row %d",rows);
   iv=1;ready_g=0;ready_n=0;start=cycle;memg=0;memn=0;cg=0;cn=0;doneg=0;donen=0;stalls=1+(rows%5);
   @(negedge clk);iv=0;
   for(j=0;j<25&&!(doneg&&donen);j=j+1) begin
    if(fg||fn) $fatal(1,"unexpected fault row %d",rows);
    if(mg&&!doneg) begin
      if(kind==0||ag!==addr||sg!==mask[3:0]||(kind==2&&wg!==wdata)) $fatal(1,"gold bus row %d",rows);
      memg=memg+1;ready_g=memg>=stalls;
    end else ready_g=0;
    if(mn&&!donen) begin
      if(kind==0||an!==addr||sn!==mask[3:0]||(kind==2&&wn!==wdata)) $fatal(1,"new bus row %d",rows);
      memn=memn+1;ready_n=memn>=stalls;
    end else ready_n=0;
    if(rg&&!doneg)begin doneg=1;cg=cycle-start;end
    if(rn&&!donen)begin donen=1;cn=cycle-start;end
    if(!(doneg&&donen)) @(negedge clk);
   end
   if(!doneg||!donen||pcg!==pcn||pcg!==epc||memg!=memn||((kind!=0)!=(memg>0))) $fatal(1,"retire/bus mismatch row %d",rows);
   if(cn!=cg+1)$fatal(1,"latency mismatch row=%d gold=%d new=%d",rows,cg,cn);
   for(i=0;i<32;i=i+1) if(g.read_rf(i[4:0])!==n.read_rf(i[4:0])||n.read_rf(i[4:0])!==expected[i]) $fatal(1,"architectural mismatch row %d reg %d",rows,i);
   rows=rows+1;delta_sum=delta_sum+cn-cg;ready_g=0;ready_n=0;
  end
 end
 $display("PASS %0d transaction equivalence cases, %0d register-value pairs, 1..5 bus stall cycles, exact added cycles %0d",rows,rows*32,delta_sum);$finish;
end
endmodule
