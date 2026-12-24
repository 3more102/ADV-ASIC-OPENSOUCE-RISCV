module tb;
 reg clk=0, reset=1, instr_valid=0, mem_ready=0;
 reg [31:0] instr=0, mem_rdata=0;
 wire ar, av, at, af, br, bv, bt, bf;
 wire [31:0] ap, aa, aw, bp, ba, bw;
 wire [3:0] as, bs;
 gold_core #(.PIPE(2)) a(clk,reset,instr_valid,instr,ar,ap,av,aa,aw,as,mem_ready,mem_rdata,at,af);
 new_core #(.PIPE(2)) b(clk,reset,instr_valid,instr,br,bp,bv,ba,bw,bs,mem_ready,mem_rdata,bt,bf);
 always #5 clk=~clk;
 integer i,j,seed=20261223, rnd, trans=0, faults=0, retired=0;
 reg [31:0] cases[0:1562]; integer fd,n,k; reg [31:0] discard;
 initial begin
 fd=$fopen("vectors.hex","r");
 for(k=0;k<1563;k=k+1) begin
  n=$fscanf(fd,"%h",cases[k]); if(n!=1)$fatal(1,"vector read");
  for(j=0;j<38;j=j+1)n=$fscanf(fd,"%h",discard);
 end
 repeat(2) @(negedge clk);
 for(i=0;i<20000;i=i+1) begin
  rnd=$random(seed); reset=(i%197==0)||(af && (rnd&7)==0);
  instr_valid=rnd[8]; mem_ready=rnd[9]; mem_rdata=$random(seed);
  instr=(rnd[3:0]==0)?$random(seed):cases[(rnd&32'h7fffffff)%1563];
  @(negedge clk);
  if({ar,ap,av,at,af}!=={br,bp,bv,bt,bf}) $fatal(1,"control mismatch %0d",i);
  if(av && {aa,aw,as}!=={ba,bw,bs}) $fatal(1,"valid payload mismatch %0d",i);
  if(a.rf_valid!==b.rf_valid) $fatal(1,"rf validity");
  for(j=1;j<32;j=j+1)if(a.rf_valid[j] && a.regs[j]!==b.regs[j])$fatal(1,"register mismatch %0d %0d",i,j);
  if(av&&mem_ready)trans=trans+1; if(af)faults=faults+1; if(at)retired=retired+1;
 end
 $display("PASS 20000 cycle protocol equivalence; completed bus samples=%0d, fault samples=%0d retired=%0d",trans,faults,retired);
 $finish;
 end
// Legal reachable one-hot state invariant after reset.
always @(negedge clk) if(!reset) begin
  if ((^b.state) === 1'bx || b.state == 0 || (b.state & (b.state - 13'd1)) != 0)
    $fatal(1,"one-hot state invariant violated: %h",b.state);
end
endmodule
