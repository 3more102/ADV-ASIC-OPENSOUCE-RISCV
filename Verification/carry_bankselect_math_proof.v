module proof(input [1023:0] rf,input [31:0] valid,input [4:0] index,output bad);
wire [31:0] select=(32'b1<<index)&{valid[31:1],1'b0};
wire [31:0] bank[0:3];
genvar k,j;
generate for(k=0;k<4;k=k+1)begin:G
 wire [31:0] part[0:7];
 for(j=0;j<8;j=j+1)begin:J
   assign part[j]=rf[(k*8+j)*32+:32]&{32{select[k*8+j]}};
 end
 assign bank[k]=part[0]|part[1]|part[2]|part[3]|part[4]|part[5]|part[6]|part[7];
end endgenerate
wire [31:0] expected=(index!=0&&valid[index])?rf[index*32+:32]:0;
assign bad=(bank[0]|bank[1]|bank[2]|bank[3])!=expected;
endmodule
