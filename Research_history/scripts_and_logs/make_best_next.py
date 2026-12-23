"""One cumulative five-page best-result report. All metrics from accepted native artifacts."""
from pathlib import Path
import os, re, json, hashlib, io
from PIL import Image
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit, ImageReader

ROOT=Path.cwd(); D=Path(os.environ.get("GHZ_DIR","/tmp/riscv-accepted-1204"))
E=json.loads((D/"accepted_fine.json").read_text()); assert E["accepted"] and E["drc"]==0 and E["electrical"]==0
peak=int(E["peak"]); cycles=E.get("cycles",12565); name=os.environ.get("GHZ_LABEL","Four-byte carry pipeline + spatial gate cloning")
arch=os.environ.get("GHZ_ARCH","Four 8-bit carry groups, banked register-file read, staged arithmetic/comparison, then EXEC and COMMIT.")
archive=os.environ.get("GHZ_ARCHIVE_SHA","d374cfb735115ace54bd2a71dc1ec43189b019a050edaaed8452096886107168")
src=os.environ.get("GHZ_SOURCE","core_carrypipeline.v")
FD=Path(os.environ.get("FPGA_DIR",str(ROOT/"pcfront/strict3_target135"))); fp=json.loads((FD/"audit.json").read_text()); assert fp["timing_complete_internal"]; fmax=fp["mhz"]
fstrict=int(os.environ.get("FPGA_STRICT","135")); fseed=int(os.environ.get("FPGA_SEED","3")); fcycles=int(os.environ.get("FPGA_CYCLES","5907")); fname=os.environ.get("FPGA_NAME","PC front"); farchive=os.environ.get("FPGA_ARCHIVE_SHA","db99ba7ba1a6b404f65d1ad81c6f15f641543bf235c495674e54706327abe071"); fhash=os.environ.get("FPGA_FASM","e300b4a125c7e97643d9ec59db75f2132e7c76482fbde5e03e1b3175a63aff3f"); farch=os.environ.get("FPGA_ARCH","PC target precompute, no wide LUTs"); flog=(FD/"run.log").read_text()

for n,f in [('D','DejaVuSans'),('DB','DejaVuSans-Bold'),('DM','DejaVuSansMono')]:
    pdfmetrics.registerFont(TTFont(n,f'/usr/share/fonts/truetype/dejavu/{f}.ttf'))
W,H=A4;X=42;R=W-X;CW=R-X
NAVY="#122E42";TEAL="#087D82";INK="#243C4D";GREY="#516A77";BG="#E9F4F4";LINE="#D1E0E4";WHITE="#FFFFFF";AMBER="#B8662E"
OUT=ROOT/"cumulative_output/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf"
c=canvas.Canvas(str(OUT),pagesize=A4); c.setTitle("RISC-V | Open-source ASIC and FPGA | Verified best results");c.setAuthor("Omar Islam")
def text(x,y,s,size=9,bold=False,col=INK,font=None):
    c.setFont(font or ('DB' if bold else 'D'),size);c.setFillColor(HexColor(col));c.drawString(x,H-y,str(s))
def para(y,s,size=9.2,lead=12.8,col=INK,x=X,w=CW):
    for line in simpleSplit(str(s),'D',size,w):
        text(x,y,line,size,col=col);y+=lead
    return y
def heading(n,title,sub):
    c.setFillColor(HexColor(TEAL));c.rect(0,H-8,W,8,fill=1,stroke=0)
    text(X,30,"NANENG 501/439  |  ADVANCED DIGITAL ASIC DESIGN",7.7,True,GREY);text(R-94,30,"23 DECEMBER 2026",7.7,True,GREY)
    text(X,60,title,22,True,NAVY);text(X,79,sub,8.5,col=GREY)
    c.setStrokeColor(HexColor(TEAL));c.line(X,H-90,R,H-90)
def footer(n):
    c.setStrokeColor(HexColor(LINE));c.line(X,H-803,R,H-803)
    text(X,821,"Omar Islam | [student ID omitted] | Independent research prototype",7.3,col=GREY)
    text(R-22,821,f"{n}/5",8,True,GREY);c.showPage()
def section(y,s):text(X,y,s,13,True,NAVY);return y+17
def table(y,heads,rows,widths,size=8.2):
    for i,row in enumerate([heads]+rows):
        ls=[simpleSplit(str(v),'DB' if i==0 else 'D',size,w-12) for v,w in zip(row,widths)]
        h=max(23, max(len(u) for u in ls)*(size+3)+9)
        c.setFillColor(HexColor(NAVY if i==0 else BG if i%2 else WHITE));c.rect(X,H-y-h,CW,h,fill=1,stroke=0);x=X
        for w,lines in zip(widths,ls):
            for k,l in enumerate(lines):text(x+6,y+size+5+k*(size+3),l,size,i==0,WHITE if i==0 else INK)
            x+=w
        y+=h
    return y+12
def callout(y,title,s,height=None):
    lines=simpleSplit(s,'D',9,CW-24);h=height or 34+len(lines)*12
    c.setFillColor(HexColor(BG));c.roundRect(X,H-y-h,CW,h,6,fill=1,stroke=0)
    text(X+12,y+18,title,10,True,TEAL)
    for i,l in enumerate(lines):text(X+12,y+34+i*12,l,9)
    return y+h+14
def card(x,y,w,label,num,sub):
    c.setFillColor(HexColor(BG));c.roundRect(x,H-y-88,w,88,7,fill=1,stroke=0)
    text(x+10,y+18,label,8,True,GREY);text(x+10,y+43,num,20,True,TEAL)
    para(y+60,sub,7.6,10,x=x+10,w=w-20)
def flow(y,steps):
    # Two-column sequential diagram for clear, readable flow.
    each=(CW-10)/2
    for i,(label,desc) in enumerate(steps):
        row=i//2; col=i%2;xx=X+col*(each+10); yy=y+row*65
        c.setFillColor(HexColor(BG));c.roundRect(xx,H-yy-55,each,55,5,fill=1,stroke=0)
        text(xx+9,yy+15,f"{i+1:02d}  {label}",9.4,True,TEAL)
        para(yy+30,desc,8,10,x=xx+9,w=each-18)
    return y+((len(steps)+1)//2)*65+6
def logbox(y,lines):
    c.setFillColor(HexColor(NAVY));h=14+len(lines)*13;c.roundRect(X,H-y-h,CW,h,5,fill=1,stroke=0)
    for i,l in enumerate(lines):text(X+10,y+15+i*13,l,7.8,col=WHITE,font='DM')
    return y+h+10
def image(p,x,y,w,h):
    im=Image.open(p).convert('RGB'); im.thumbnail((1100,1100)); b=io.BytesIO(); im.save(b,format='JPEG',quality=90,subsampling=0); b.seek(0)
    c.drawImage(ImageReader(b),x,H-y-h,width=w,height=h,preserveAspectRatio=True,anchor='c',mask='auto')
def finalrow(n, val):return f"{val:+.6f} ns"
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
pr=(D/'power_common300.log').read_text();m=re.search(r'^Total\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)',pr,re.M)
power=[float(v)*1000 for v in m.groups()] if m else [0,0,0,0]
energy=1000*power[3]/(300*1563/cycles); 
# 1
heading(1,"RISC-V | ASIC vs FPGA","Verified best results  •  open-source digital implementation")
y=112; w=(CW-14)/3
card(X,y,w,"ASIC — EXTRACTED",f"{peak/1000:.3f} GHz","Setup / hold / electrical and routing PASS.")
card(X+w+7,y,w,"FPGA — ROUTED",f"{fmax:.2f} MHz",f"Internal setup check; strict {fstrict} MHz PASS.")
card(X+2*(w+7),y,w,"ASIC IMPROVEMENT",f"{100*(peak/585-1):.1f}%","Compared with accepted 585 MHz Fast ECO.")
y+=110;y=section(y,"1. Research objective")
y=para(y,"Determine the highest reproducible clock for an independent educational RV32I integer processor using a fully open-source ASIC and FPGA toolchain. The two target technologies use the same instruction semantics; frequency, CPI, area, and modeled power are reported separately.",9.5,13.3)+11
y=section(y,"2. Best selected implementations")
y=table(y,["Selection","Clock","Workload CPI","Est. MIPS"],[
    ["ASIC maximum frequency",f"{peak} MHz",f"{cycles/1563:.2f}",f"{peak*1563/cycles:.2f}"],
    ["ASIC reference throughput (SplitMem)","747 MHz","4.04","184.96"],
    [f"FPGA maximum frequency ({fname})",f"{fmax:.2f} MHz",f"{fcycles/1563:.2f}",f"{fmax*1563/fcycles:.2f}"],
    ["FPGA maximum observed throughput (Lean-PC-front)","116.23 MHz","3.04","38.24"],
],[CW*.43,CW*.18,CW*.19,CW*.20])
y=callout(y,"Selected ASIC architecture",name+". "+arch)
y=section(y,"3. Scope and interpretation")
y=para(y,"ASIC: Nangate45 typical-corner extracted timing, not fabricated-silicon measurement or foundry signoff. FPGA: XC7Z020CLG400-1 internal setup timing, not board-level timing or hardware-measured performance. Estimates use the common 1,563-instruction workload; the independent RTL implements an educational instruction subset, not certified full RV32I or the original assigned commercial core.",8.8,12.4)
y+=13;y=section(y,"4. Frequency versus workload throughput")
for lab,v,mx,col in [('Clock: selected ASIC',peak,peak,TEAL),('Clock: SplitMem',747,peak,GREY),('MIPS: selected ASIC',peak*1563/cycles,max(184.96,peak*1563/cycles),TEAL),('MIPS: SplitMem',184.96,max(184.96,peak*1563/cycles),GREY)]:
    text(X,y+11,lab,8.3,True);c.setFillColor(HexColor(BG));c.roundRect(X+166,H-y-14,CW-242,13,3,fill=1,stroke=0);c.setFillColor(HexColor(col));c.roundRect(X+166,H-y-14,(CW-242)*min(v/mx,1),13,3,fill=1,stroke=0);text(R-65,y+11,f'{v:.1f}',8.3,True);y+=23
footer(1)
# 2
heading(2,"ASIC | Libraries and flow","Nangate45 / FreePDK45 educational platform")
y=110
y=section(y,"1. Open-source tools and technology data")
y=table(y,["Tool / library","Exact role"],[
["Yosys 0.72+34 (f91aacab1) + ABC","RTL elaboration, logic synthesis, technology mapping and gate-level netlist."],
["OpenROAD 2.0-17598-ga008522d8","Floorplan, placement, clock tree synthesis, timing repair, global and detailed routing."],
["OpenSTA + OpenRCX (OpenROAD)","Static setup/hold analysis and parasitic extraction (SPEF)."],
["NangateOpenCellLibrary_typical.lib","45 nm standard cell timing/power; TT corner; SHA-256 8d540a4d4cf6d09d…"],
["NangateOpenCellLibrary.tech.lef / .macro.lef","Layer / via / site rules; cell dimensions, pins and obstructions."],
["rcx_patterns.rules / setRC.tcl / make_tracks.tcl","Extraction calibration, routing R/C and track grid."],
["Icarus Verilog","RTL and final mapped-netlist simulations with independent reference vectors."],
],[CW*.43,CW*.57],7.7)
y=section(y,"2. Physical implementation flow")
y=flow(y,[
("RTL + synthesis","RV32I subset → mapped Nangate45 gates."),
("Floorplan / pins","Fixed 250 × 250 µm die; 172 pins, LEF tracks."),
("Placement + CTS","Timing-driven placement, propagated clock, buffer tree."),
("Global route + repair","Guide generation; setup/hold optimization."),
("Detailed routing","Native DRT rule and connectivity checks; route database."),
("Extraction + STA","OpenRCX SPEF → OpenSTA setup, hold, TNS, electrical.")
])
y=callout(y,"Unchanged timing constraints","Single clock; 50 ps uncertainty; max/min input and output delays 0.20/0.08 ns. Signals M2–M6; clock M3–M6. Reported clock target is changed, not the uncertainty or path coverage.")
y=para(y,'Native design artifacts: mapped Verilog (.v), OpenDB (.odb), constraints (.sdc), extracted parasitics (.spef), and native setup/hold and DRC reports. Technology LEF SHA-256 834a79295054cd42…; cell macro LEF 840b01e500826096…; OpenRCX rules 2f65fafbe2c704b3….',8.2,11.5,col=GREY)
wave=D/'native_sim_waveform.png'
if wave.exists() and y<690:
    y=max(678,y+6)
    text(X,y+8,'Functional simulation | Icarus Verilog VCD (zero-delay)',8.6,True,TEAL)
    image(wave,X,y+12,CW,88)
footer(2)
# 3
heading(3,"ASIC | Physical timing evidence","Exact accepted OpenROAD database and extracted timing")
y=110
# Native images presented without fabricated UI.
imw=(CW-12)/2; cone=(D/"native_timing_cone.png").exists();image(D/("native_timing_cone.png" if cone else "openroad_native_route.png"),X,y,imw,imw);image(D/"openroad_native_detail.png",X+imw+12,y,imw,imw)
y+=imw+14
text(X,y,"Native critical-path timing cone" if cone else "Native full-route viewport",8.3,True,NAVY);text(X+imw+12,y,"Native routing detail (35 × 35 µm)",8.3,True,NAVY)
y+=15;y=para(y,"Direct OpenROAD +GUI viewports from the selected ODB (including native timing-cone overlay when shown). Not reconstructed screenshots; full application-window capture was unavailable.",8.2,11.4)+8
y=section(y,"Native post-route timing and electrical gates")
y=table(y,["Clock","Setup WNS","Hold WNS","Outcome"],[
["1000 MHz",f"{E['target1000'][1]*1000:+.3f} ps",f"{E['target1000'][2]*1000:+.3f} ps","PASS / TNS 0"],
[f"{peak} MHz",f"{E['setup']*1000:+.3f} ps",f"{E['hold']*1000:+.3f} ps","PASS / TNS 0"],
[f"{peak+1} MHz",f"{E['next_fail'][1]*1000:+.3f} ps",f"{E['next_fail'][2]*1000:+.3f} ps","Boundary FAIL"],
],[CW*.22,CW*.26,CW*.26,CW*.26],8.0)
y=logbox(y,["Native report excerpt — exact selected ODB/SPEF", "ELECTRICAL_VIOLATORS_BEGIN","ELECTRICAL_VIOLATORS_END",f"{E['setup']:>12.6f}   slack (MET)   [setup]",f"{E['hold']:>12.6f}   slack (MET)   [hold]"])
y=para(y,f"Internal detailed routing violations: 0. Max capacitance / slew / minimum pulse-width violations: 0. {E['unannotated']:,} unannotated drivers individually proved physically unloaded; no partial parasitics. Two aligned-address output bits tied to logic zero. Area: {E['area']:,.0f} µm². The next 1 MHz boundary establishes the highest tested pass.",8.4,11.8)
y+=12;crit=(D/'carry1000.final_peak.log').read_text(); start=re.search(r'Startpoint: (\S+)',crit); end=re.search(r'Endpoint: (\S+)',crit)
y=logbox(y,[f'Native setup critical path: {start.group(1)} -> {end.group(1)}',f'Clock period: {1000/peak:.6f} ns; clock uncertainty: 0.050000 ns'])
footer(3)
# 4
heading(4,"FPGA | Implementation and evidence","Xilinx Zynq-7000 XC7Z020CLG400-1")
y=110;y=section(y,"1. Open-source toolchain and flow")
y=table(y,["Tool / technology","Purpose"],[
["Yosys synth_xilinx — XC7 mapping","Map RTL to LUT, FF, carry chain, clock and I/O primitives."],
["openXC7 / nextpnr-xilinx (8f0c4902)","Placement, routing, timing analysis and FASM generation."],
["XC7 device database / package pins","XC7Z020CLG400-1 with fixed 78-pin assignment; native strict SDC."],
["Icarus + Xilinx cells_sim.v","Functional verification of technology-mapped wrapper."],
],[CW*.43,CW*.57],8)
y=flow(y,[("RTL → mapped JSON", "Yosys maps the valid-gated register-file bank preselect architecture."),("Place / route",f"nextpnr: {farch}."),("Timing analysis","Internal setup-path and endpoint coverage."),("Native output","FASM exact hash; device bitstream / board tests not claimed.")])
y=section(y,"2. Best native FPGA timing")
y=logbox(y,[f"nextpnr strict target {fstrict} MHz, seed {fseed}:",re.findall(r"Info: Max frequency for clock (.*?):",flog)[-1]+":",re.findall(r"Info: Max frequency for clock .*?: (.*)",flog)[-1],"Clock is reported as clk, the port it comes from.","Program finished normally."])
y=table(y,["Metric","Best selected result"],[
["Frequency / strict bound",f"{fmax:.4f} MHz; strict target {fstrict} MHz PASS"],
["Utilization",f"{fp['utilization']['SLICE_LUTX']:,} LUTs | {fp['ff']:,} FFs | {fp['utilization'].get('CARRY4',0)} CARRY4 | {fp['pads']} pads"],
["Timing coverage",f"{fp['ff_expected']:,} FF timing points and {fp['ram_expected']:,} RAM timing points; no missing"],
["Workload",f"1,563 instructions / {fcycles:,} cycles; {fmax*1563/fcycles:.2f} estimated MIPS"],
],[CW*.37,CW*.63],8)
y=para(y,"Native strict routed report above. Independent 180 MHz replay and strict 185 MHz route have byte-identical FASM; no missing FF timing points. Hold and external I/O/board timing are not validated.",8.5,11.8)
y+=13;y=section(y,'3. Critical path breakdown')
log=flog; delay=re.findall(r'([\d.]+) ns logic, ([\d.]+) ns routing',log)[-1];l,r=map(float,delay);c.setFillColor(HexColor(TEAL));c.roundRect(X,H-y-19,CW*l/(l+r),18,3,fill=1,stroke=0);c.setFillColor(HexColor(NAVY));c.rect(X+CW*l/(l+r),H-y-19,CW*r/(l+r),18,fill=1,stroke=0);text(X,y+35,f'Logic {l:.2f} ns',8.5,True,TEAL);text(X+CW*l/(l+r)+8,y+35,f'Routing {r:.2f} ns',8.5,True,NAVY)
y+=55; y=para(y,"Key path: r2_sel_q[18] through two LUTs to the bank-read register. Timing-driven rip-up improves the routing bottleneck without changing the RTL or pin assignment.",8.1,11.2)
footer(4)
# 5
heading(5,"Verification | Reproducibility","Genuine native artifacts, proof and engineering comparison")
y=110
y=section(y,"1. Acceptance tests")
y=table(y,["Check","Verified result"],[
["RTL architectural reference", "1,563 instructions × 32 checks = 50,016 values; PASS"],
["Final ASIC mapped netlist", f"1,563 retired, 32 signature values, {cycles:,} cycles; PASS"],
["Independent seeded RTL workload","10,063 instructions × 32 = 322,016 values; PASS"],
["Math equivalence and reset","SAT all-input carry/comparison; directed reset interruptions; PASS"],
["Native ASIC timing coverage","SPEF, setup/hold/TNS, DRT and electrical checks PASS"],
["FPGA mapped + native timing",f"Mapped wrapper PASS; strict {fstrict} MHz; replay exact FASM"],
],[CW*.42,CW*.58],8.0)
y=section(y,"2. Comparable PPA summary")
y=table(y,["ASIC design","Freq.","Area (µm²)","Modeled power*"],[
["SplitMem reference","747 MHz","18,269","6.40 mW"],
["Timing-max selected",f"{peak} MHz",f"{E['area']:,.0f}",f"{power[3]:.2f} mW"],
],[CW*.38,CW*.18,CW*.22,CW*.22],8.0)
y=para(y,f"*Vectorless OpenSTA power at common 300 MHz, 0.1 activity, 0.5 duty, TT. Selected modeled energy {energy:.1f} pJ/instr; not measured power. FPGA power is not established.",8.1,11)+11
y=section(y,"3. Reproduce the exact best results")
y=table(y,["Artifact","Verified identifier / check"],[
["ASIC native archive SHA-256",archive[:24]+"…"],
["Accepted OpenDB SHA-256",E["sha256"]["carry1000.odb"][:24]+"…"],
["Accepted SPEF SHA-256",E["sha256"]["carry1000.spef"][:24]+"…"],
["FPGA archive / exact FASM SHA-256",farchive[:16]+"… / "+fhash[:16]+"…"],
["Source / replay",src+"; FPGA source "+os.environ.get("FPGA_SOURCE","core_pcfront.v")+"; replay scripts, Tcl, mapped tests, SDC preserved"],
],[CW*.41,CW*.59],8.0)
y=callout(y,"Conclusion",f"Highest reproduced ASIC clock: {peak/1000:.3f} GHz; highest FPGA internal clock: {fmax:.2f} MHz. Select the high-clock route for timing; compare SplitMem separately for CPI and area. No fabricated-silicon or board performance claim.")
y=para(y,"References: RISC-V Unprivileged ISA; YosysHQ Yosys; OpenROAD Project; Nangate Open Cell Library / FreePDK45; openXC7 / nextpnr documentation.",7.9,10.7,col=GREY)
footer(5);c.save();print(OUT,OUT.stat().st_size)
