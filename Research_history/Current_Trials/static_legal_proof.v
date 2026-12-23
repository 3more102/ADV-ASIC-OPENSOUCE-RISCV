module static_legal_proof(input [31:0] ir,input [1:0] jalr_low,output ok);
wire op_lui=ir[6:0]==7'h37,op_auipc=ir[6:0]==7'h17,op_jal=ir[6:0]==7'h6f,op_jalr=ir[6:0]==7'h67,op_branch=ir[6:0]==7'h63,op_imm=ir[6:0]==7'h13,op_reg=ir[6:0]==7'h33,op_load=ir[6:0]==7'h03,op_store=ir[6:0]==7'h23;
wire [7:0] fsel=8'b1<<ir[14:12];
wire fzero=ir[31:25]==0,fsub=ir[31:25]==7'h20;
wire opalu_ok=(!op_reg||fzero||(fsub&&(fsel[0]||fsel[5])))&&!(fsel[1]&&!fzero)&&!(fsel[5]&&!fzero&&!fsub);
wire recognized_op=op_lui|op_auipc|op_jal|op_jalr|op_branch|op_imm|op_reg|op_load|op_store;
wire old_bad=!recognized_op|(op_jal&ir[21])|(op_jalr&(!fsel[0]|jalr_low[1]))|((op_imm|op_reg)&!opalu_ok)|(op_branch&!(fsel[0]|fsel[1]|fsel[4]|fsel[5]|fsel[6]|fsel[7]));
wire old_write=op_lui||op_auipc||(op_jal&&!ir[21])||(op_jalr&&fsel[0]&&!jalr_low[1])||((op_imm||op_reg)&&opalu_ok);
 function static_bad(input [31:0] x);
 reg [6:0] opc, f7d; reg [2:0] f3d; reg al_ok;
 begin
   opc=x[6:0];f3d=x[14:12];f7d=x[31:25];
   al_ok=(opc!=7'h33 || f7d==0 || (f7d==7'h20 && (f3d==0 || f3d==5))) &&
         !(f3d==1 && f7d!=0) && !(f3d==5 && f7d!=0 && f7d!=7'h20);
   case(opc)
     7'h37,7'h17,7'h03,7'h23:static_bad=0;
     7'h6f:static_bad=x[21];
     7'h67:static_bad=f3d!=0;
     7'h13,7'h33:static_bad=!al_ok;
     7'h63:static_bad=(f3d==2 || f3d==3);
     default:static_bad=1;
   endcase
 end
 endfunction
wire new_bad=static_bad(ir)|(op_jalr&&jalr_low[1]);
wire new_write=(!static_bad(ir)&&(op_lui||op_auipc||op_jal||op_imm||op_reg))||(op_jalr&&ir[14:12]==0&&!jalr_low[1]);
assign ok=(old_bad==new_bad)&&(old_write==new_write);
endmodule
