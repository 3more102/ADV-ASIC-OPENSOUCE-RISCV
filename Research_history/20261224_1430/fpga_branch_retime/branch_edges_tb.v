module tb;
reg clk=0,reset=1,instr_valid=0,mem_ready=1;
reg [31:0] instr=0,mem_rdata=0;
wire ar,av,at,af,br,bv,bt,bf;wire [31:0] ap,aa,aw,bp,ba,bw;wire [3:0] as,bs;
gold_core #(.PIPE(2)) a(clk,reset,instr_valid,instr,ar,ap,av,aa,aw,as,mem_ready,mem_rdata,at,af);
new_core #(.PIPE(2)) b(clk,reset,instr_valid,instr,br,bp,bv,ba,bw,bs,mem_ready,mem_rdata,bt,bf);
always #5 clk=~clk;
integer tests=0,checks=0,i,j,k,m;reg [31:0] vals[0:7];reg taken,legal;reg [12:0] off;reg [31:0] wanted;
task eq_now;begin
 if({ar,ap,av,at,af}!=={br,bp,bv,bt,bf})$fatal(1,"gold/candidate branch trace mismatch");
 if(av && {aa,aw,as}!=={ba,bw,bs})$fatal(1,"bus mismatch");
 checks=checks+1;
end endtask
task rst;begin
 reset=1;instr_valid=0;repeat(2) @(negedge clk);eq_now;reset=0;
 if(!ar||af||ap!=0)$fatal(1,"reset");
end endtask
task issue(input [31:0] ins);integer cycles;begin
 if(!ar||!br)$fatal(1,"not ready");instr=ins;instr_valid=1;@(negedge clk);instr_valid=0;eq_now;
 cycles=0;while(!at&&!af)begin @(negedge clk);eq_now;cycles=cycles+1;if(cycles>30)$fatal(1,"timeout");end
end endtask
task load(input [4:0] rd,input [31:0] v);reg[31:0] up;begin
 up=(v+32'h800)>>12;
 issue({up[19:0],rd,7'h37});if(af)$fatal(1,"lui");
 issue({v[11:0],rd,3'b000,rd,7'h13});if(af)$fatal(1,"addi");
end endtask
function [31:0] branch(input [2:0] f,input [12:0] imm);begin
 branch={imm[12],imm[10:5],5'd2,5'd1,f,imm[4:1],imm[11],7'h63};
end endfunction
initial begin
 vals[0]=0;vals[1]=1;vals[2]=32'hffffffff;vals[3]=32'h80000000;
 vals[4]=32'h7fffffff;vals[5]=32'h80000001;vals[6]=32'h00010000;vals[7]=32'hfffffffe;
 for(i=0;i<8;i=i+1)for(j=0;j<8;j=j+1)for(k=0;k<8;k=k+1)for(m=0;m<2;m=m+1)begin
  rst;load(1,vals[i]);load(2,vals[j]);if(ap!==16)$fatal(1,"expected pc16");
  if(a.read_rf(1)!==vals[i]||b.read_rf(1)!==vals[i]||a.read_rf(2)!==vals[j]||b.read_rf(2)!==vals[j])$fatal(1,"load constants mismatch");
  legal=k!=2&&k!=3;
  case(k)
   0:taken=vals[i]==vals[j];1:taken=vals[i]!=vals[j];
   4:taken=$signed(vals[i])<$signed(vals[j]);5:taken=$signed(vals[i])>=$signed(vals[j]);
   6:taken=vals[i]<vals[j];7:taken=vals[i]>=vals[j];default:taken=0;
  endcase
  off=m?13'd2:13'd8;
  issue(branch(k[2:0],off));
  if(!legal||(taken&&m))begin if(!af||at||ap!==16)$fatal(1,"expected fault f3=%0d taken=%0d",k,taken);end
  else begin wanted=taken?16+off:20;if(af||!at||ap!==wanted)$fatal(1,"expected branch pc f3=%0d taken=%0d got %h want %h",k,taken,ap,wanted);end
  tests=tests+1;
 end
 $display("PASS directed branch edge scenarios=%0d cycle_trace_checks=%0d",tests,checks);$finish;
end
endmodule
