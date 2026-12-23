module proof(input [31:0] a,b,input cin,output bad);
wire [4:0] raw[0:7]; wire [7:0] g,p,lt,eq,c;wire [31:0] sum;
 function [7:0] prefix_carry;
 input [7:0] g,p;input cin;
 reg [7:0] g1,p1,g2,p2,g3,p3;
 begin
   g1=g|(p&(g<<1));p1=p&(p<<1);
   g2=g1|(p1&(g1<<2));p2=p1&(p1<<2);
   g3=g2|(p2&(g2<<4));
   // Carry entering each group: prefix generate or propagate incoming carry.
   prefix_carry[0]=cin;
   prefix_carry[1]=g3[0]|(p[0]&cin);
   prefix_carry[2]=g3[1]|((&p[1:0])&cin);
   prefix_carry[3]=g3[2]|((&p[2:0])&cin);
   prefix_carry[4]=g3[3]|((&p[3:0])&cin);
   prefix_carry[5]=g3[4]|((&p[4:0])&cin);
   prefix_carry[6]=g3[5]|((&p[5:0])&cin);
   prefix_carry[7]=g3[6]|((&p[6:0])&cin);
 end endfunction
 function less_group;
 input [7:0] lt,eq;
 integer l;
 begin less_group=lt[7];for(l=6;l>=0;l=l-1)begin
   if ((eq >> (l+1)) == (8'hff >> (l+1))) less_group=less_group|lt[l];
 end end
 endfunction

assign c=prefix_carry(g,p,cin);
genvar k;
generate for(k=0;k<8;k=k+1)begin:G
 assign raw[k]={1'b0,a[k*4+:4]}+{1'b0,b[k*4+:4]};
 assign g[k]=raw[k][4];assign p[k]=&(a[k*4+:4]^b[k*4+:4]);
 assign lt[k]=a[k*4+:4]<b[k*4+:4];assign eq[k]=a[k*4+:4]==b[k*4+:4];
 assign sum[k*4+:4]=raw[k][3:0]+c[k];
end endgenerate
assign bad=(sum!=(a+b+cin))|(less_group(lt,eq)!=(a<b))|((&eq)!=(a==b));
endmodule
