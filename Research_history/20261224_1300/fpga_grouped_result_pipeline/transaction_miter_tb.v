module tb;
reg clk=0,reset=1,iv=0,ma_ready=0,mb_ready=0;
reg [31:0] ins=0,mem_data=0;
wire ar,av,at,af,br,bv,bt,bf;
wire [31:0] ap,aa,aw,bp,ba,bw;wire [3:0] as,bs;
gold_core #(.PIPE(2)) a(clk,reset,iv,ins,ar,ap,av,aa,aw,as,ma_ready,mem_data,at,af);
new_core #(.PIPE(2)) b(clk,reset,iv,ins,br,bp,bv,ba,bw,bs,mb_ready,mem_data,bt,bf);
always #5 clk=~clk;
reg [31:0] cases[0:1562];integer fd,r,i,j,k,seed=20261224,rnd,delay_cyc,da,db,na,nb,done_a,done_b,fa,fb,ret_a,ret_b,limit,transactions=0,retired=0,faults=0;
reg [31:0] discard,addr_a,addr_b,data_a,data_b;reg [3:0] strb_a,strb_b;
task reset_both;begin
 reset=1;iv=0;ma_ready=0;mb_ready=0;@(negedge clk);reset=0;
 if(!ar||!br||af||bf||av||bv||ap!==0||bp!==0)$fatal(1,"reset");
end endtask
initial begin
 fd=$fopen("vectors.hex","r");for(i=0;i<1563;i=i+1)begin
  r=$fscanf(fd,"%h",cases[i]);if(r!=1)$fatal(1,"vector read");
  for(j=0;j<38;j=j+1)r=$fscanf(fd,"%h",discard);
 end
 repeat(2)@(negedge clk);reset_both();
 for(i=0;i<512;i=i+1)begin
  if(i%31==0)reset_both();
  if(!ar||!br)$fatal(1,"not ready");
  rnd=$random(seed)&32'h7fffffff;ins=cases[rnd%1563];
  if(i%41==0)ins=32'hffffffff;
  mem_data=$random(seed);rnd=$random(seed)&32'h7fffffff;delay_cyc=rnd%5;
  iv=1;@(negedge clk);iv=0;
  da=0;db=0;na=0;nb=0;done_a=0;done_b=0;fa=0;fb=0;ret_a=0;ret_b=0;
  for(limit=0;limit<50&&(!done_a||!done_b);limit=limit+1)begin
   ma_ready=0;mb_ready=0;
   if(av)begin
    if(da==0)begin addr_a=aa;data_a=aw;strb_a=as;end
    else if(aa!==addr_a||as!==strb_a||(as!=0&&aw!==data_a))$fatal(1,"A bus unstable");
    if(da==delay_cyc)begin ma_ready=1;na=na+1;end
    da=da+1;
   end
   if(bv)begin
    if(db==0)begin addr_b=ba;data_b=bw;strb_b=bs;end
    else if(ba!==addr_b||bs!==strb_b||(bs!=0&&bw!==data_b))$fatal(1,"B bus unstable");
    if(db==delay_cyc)begin mb_ready=1;nb=nb+1;end
    db=db+1;
   end
   if(!done_a&&(at||af))begin done_a=1;fa=af;ret_a=at;end
   if(!done_b&&(bt||bf))begin done_b=1;fb=bf;ret_b=bt;end
   @(negedge clk);
  end
  ma_ready=0;mb_ready=0;
  if(!done_a||!done_b||fa!=fb||ret_a!=ret_b||na!=nb||na>1||ap!==bp)$fatal(1,"transaction mismatch %0d ins=%h A=%h B=%h",i,ins,ap,bp);
  if(na&&(addr_a!==addr_b||strb_a!==strb_b||(strb_a!=0&&data_a!==data_b)))$fatal(1,"bus mismatch");
  for(j=0;j<32;j=j+1)if(a.read_rf(j[4:0])!==b.read_rf(j[4:0]))$fatal(1,"register mismatch");
  transactions=transactions+na;retired=retired+ret_a;faults=faults+fa;
  if(fa)reset_both();
 end
 $display("PASS 512 latency-tolerant randomized instructions; retired=%0d faults=%0d handshakes=%0d register_comparisons=16384",retired,faults,transactions);
 $finish;
end
endmodule
