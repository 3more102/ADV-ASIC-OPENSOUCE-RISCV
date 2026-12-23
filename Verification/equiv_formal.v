module proof(input clk,input d,input x,input y,output ok);
wire a,an,b,bn,c,cn,q1,qn1,o,z,nor_out;
DFF_X2 old1(.D(d),.CK(clk),.Q(a),.QN(an));
DFFRS_X2 new1(.D(d),.CK(clk),.RN(1'b1),.SN(1'b1),.Q(b),.QN(bn));
DFF_X1 old2(.D(d),.CK(clk),.Q(q1),.QN(qn1));
SDFF_X1 new2(.D(d),.CK(clk),.SE(1'b0),.SI(1'b0),.Q(c),.QN(cn));
OR2_X4 orig1(.A1(x),.A2(y),.ZN(o));
INV_X2 orig2(.A(o),.ZN(z));
NOR2_X2 fused(.A1(x),.A2(y),.ZN(nor_out));
assign ok=({a,an,q1,qn1,z}=={b,bn,c,cn,nor_out});
endmodule
