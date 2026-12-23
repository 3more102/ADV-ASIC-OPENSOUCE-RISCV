module proof(input [6:0] op,input[2:0] f3,input fzero,fsub,taken,input [31:0] pc,a,addr_imm,pc_imm,output ok);
wire lu=op==7'h37,au=op==7'h17,jal=op==7'h6f,jr=op==7'h67,br=op==7'h63,imm=op==7'h13,rr=op==7'h33,ld=op==7'h03,st=op==7'h23;
wire [7:0] f=8'b1<<f3;
wire opok=(!rr || fzero || (fsub && (f[0]||f[5]))) && !(f[1]&&!fzero) && !(f[5]&&!fzero&&!fsub);
wire [31:0] aligned_pc={pc[31:2],2'b0};
wire [31:0] p4=aligned_pc+32'd4, ptarget=aligned_pc+pc_imm, addr=a+addr_imm;
wire [1:0] low=a[1:0]+addr_imm[1:0];
wire branch_ok=f[0]|f[1]|f[4]|f[5]|f[6]|f[7];
wire known=lu|au|jal|jr|br|imm|rr|ld|st;
wire [31:0] nextpc=jal?ptarget:jr?(addr&32'hfffffffe):(br&&taken&&branch_ok)?ptarget:p4;
wire oldbad=!known|(jr&&!f[0])|(br&&!branch_ok)|((imm|rr)&!opok)|(|nextpc[1:0]);
wire newbad=!known|(jal&(|pc_imm[1:0]))|(jr&(!f[0]|low[1]))|((imm|rr)&!opok)|(br&!branch_ok)|(br&taken&branch_ok&(|pc_imm[1:0]));
assign ok=oldbad==newbad;
endmodule
