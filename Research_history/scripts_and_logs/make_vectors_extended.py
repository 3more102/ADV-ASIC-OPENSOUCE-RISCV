import random
r=random.Random(20261223)
U=0xffffffff
regs=[0]*32
pc=0
def s(x): return x if x<0x80000000 else x-(1<<32)
def R(f7,f3,rd,a,b): return f7<<25|b<<20|a<<15|f3<<12|rd<<7|0x33
def I(imm,f3,rd,a,op=0x13): return (imm&4095)<<20|a<<15|f3<<12|rd<<7|op
def S(imm,f3,a,b): return ((imm&4095)>>5)<<25|b<<20|a<<15|f3<<12|(imm&31)<<7|0x23
def B(imm,f3,a,b): return ((imm>>12)&1)<<31|((imm>>5)&63)<<25|b<<20|a<<15|f3<<12|((imm>>1)&15)<<8|((imm>>11)&1)<<7|0x63
def J(imm,rd): return ((imm>>20)&1)<<31|((imm>>1)&1023)<<21|((imm>>11)&1)<<20|((imm>>12)&255)<<12|rd<<7|0x6f
def alu(f,a,b,sub=False,arith=False):
    return [lambda:a-b if sub else a+b,lambda:a<<(b&31),lambda:int(s(a)<s(b)),lambda:int(a<b),lambda:a^b,lambda:s(a)>>(b&31) if arith else a>>(b&31),lambda:a|b,lambda:a&b][f]()&U
stats={}
def write(out,ins,rd,val,nextpc,kind=0,addr=0,mask=0,wdata=0,word=0):
    global pc
    if rd: regs[rd]=val&U
    pc=nextpc&U
    out.write(' '.join(f'{x:08x}' for x in [ins,word,kind,addr&U,mask,wdata&U,pc,*regs])+'\n')
with open('vectors.hex','w') as out:
    for rd in range(1,32):
        imm=r.randrange(1<<20)<<12
        write(out,imm|rd<<7|0x37,rd,imm,pc+4)
    for n in range(10000):
        t=n%8; a,b,rd=[r.randrange(32) for _ in range(3)]; av,bv=regs[a],regs[b]
        f=r.randrange(8); imm=r.randrange(-2048,2048); sh=r.randrange(32)
        stats[t]=stats.get(t,0)+1
        if t==0:
            alt=f in (0,5) and r.randrange(2)
            write(out,R(32 if alt else 0,f,rd,a,b),rd,alu(f,av,bv,f==0 and alt,f==5 and alt),pc+4)
        elif t==1:
            alt=f==5 and r.randrange(2)
            im=sh|(1024 if alt else 0) if f in (1,5) else imm
            write(out,I(im,f,rd,a),rd,alu(f,av,(sh if f in (1,5) else imm)&U,arith=alt),pc+4)
        elif t==2:
            ui=r.randrange(1<<20)<<12; op=r.choice([0x37,0x17])
            write(out,ui|rd<<7|op,rd,ui+(pc if op==0x17 else 0),pc+4)
        elif t==3:
            f=r.choice([0,1,4,5,6,7]); im=r.randrange(-64,64)*4
            take={0:av==bv,1:av!=bv,4:s(av)<s(bv),5:s(av)>=s(bv),6:av<bv,7:av>=bv}[f]
            write(out,B(im,f,a,b),0,0,pc+(im if take else 4))
        elif t==4:
            im=r.randrange(-256,256)*4
            write(out,J(im,rd),rd,pc+4,pc+im)
        elif t==5:
            im=imm-((av+imm)&3)
            if im < -2048: im+=4
            write(out,I(im,0,rd,a,0x67),rd,pc+4,av+im)
        elif t==6:
            f=r.choice([0,1,2,4,5]); align={0:1,1:2,2:4,4:1,5:2}[f]; im=imm-((av+imm)%align)
            if im < -2048: im+=align
            addr=(av+im)&U; word=r.getrandbits(32); size=align*8; x=(word>>(8*(addr&3)))&((1<<size)-1)
            if f<2 and x>>(size-1): x-=1<<size
            write(out,I(im,f,rd,a,3),rd,x,pc+4,1,addr&~3,word=word)
        else:
            f=r.randrange(3); align=1<<f; im=imm-((av+imm)%align)
            if im < -2048: im+=align
            addr=(av+im)&U
            write(out,S(im,f,a,b),0,0,pc+4,2,addr&~3,((1<<align)-1)<<(addr&3),bv<<(8*(addr&3)))
    for k in range(32):
        write(out,S(k*4,2,0,k),0,0,pc+4,2,k*4,15,regs[k])
print('vectors',sum(stats.values())+63,'classes',stats)
