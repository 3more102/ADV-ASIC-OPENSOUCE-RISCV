from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit, ImageReader
from PIL import Image
import os,json,re,hashlib,io
D=Path(os.getenv("GHZ_DIR","/tmp/asic2001_report")); F=Path(os.getenv("FPGA_DIR","/tmp/bankselect_replay/router_tmg_target185")); 
E=json.loads((D/'accepted_fine.json').read_text()); fp=json.loads((F/'audit.json').read_text()); assert E['accepted'] and E['drc']==0 and E['electrical']==0 and fp['timing_complete_internal']
peak=int(E['peak']); cycles=int(E['cycles']); fmax=float(fp['mhz']); fstrict=int(os.getenv('FPGA_STRICT','185')); fcycles=int(os.getenv('FPGA_CYCLES','12752')); fh=os.getenv('FPGA_FASM','d271cc7559b6ff670f6a5aa929a0e599c5d910449373bab6f921b3876065908f'); ah=os.getenv('GHZ_ARCHIVE_SHA','513577cea6e6890707ff169f09f40c8dc15134c1b916eff2334e9f3391e9ac73'); fa=os.getenv('FPGA_ARCHIVE_SHA','76854d88e9ad838afe6e65022de2a0ab12c7406257c1330e1629d8abf558b0d7')
second=Path(os.environ['FPGA_ALT_DIR']) if os.environ.get('FPGA_ALT_DIR') else None
alt=json.loads((second/'audit.json').read_text()) if second else None
alt_hash=os.getenv('FPGA_ALT_FASM','')
flog=(F/'run.log').read_text(); native_line=re.findall(r'Info: Max frequency for clock .*?: (.*)',flog)[-1]; logic,routing=map(float,re.findall(r'([\d.]+) ns logic, ([\d.]+) ns routing',flog)[-1]); crit=(D/'carry1000.final_peak.log').read_text(); start=re.search(r'Startpoint: (\S+)',crit).group(1); end=re.search(r'Endpoint: (\S+)',crit).group(1)
g3path=os.getenv('FPGA_GRADE3_DIR');g3=json.loads((Path(g3path)/'audit.json').read_text()) if g3path else None
g3sha=os.getenv('FPGA_GRADE3_FASM','')
asap_path=os.getenv('ASAP7_EVIDENCE');asap=json.loads(Path(asap_path).read_text()) if asap_path else None
physical=json.loads(Path(os.environ['PHYSICAL_EVIDENCE']).read_text()); phydir=Path(os.environ['PHYSICAL_DIR']);assert physical['nominal_mhz']==2538 and physical['ss_mhz']==2281 and physical['artificial_stress_mhz']==2520 and physical['native_DRT']==0
hdir=Path(os.environ['HOLD12_DIR']);hold12=json.loads(Path(os.environ['HOLD12_EVIDENCE']).read_text());assert hold12['nominal_mhz']==2538 and hold12['ss_mhz']==2281 and hold12['artificial_stress_mhz']==2519 and hold12['native_DRT']==0 and hold12['ff_hold']['negative_endpoints']==253
fill=json.loads(Path(os.environ['FILL_EVIDENCE']).read_text()) if os.getenv('FILL_EVIDENCE') else None
clean=json.loads(Path(os.environ['CLEAN_EVIDENCE']).read_text()) if os.getenv('CLEAN_EVIDENCE') else None
pr=(D/'power_common300.log').read_text(); pm=re.search(r'^Total\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)',pr,re.M); power=float(pm.group(4))*1000 if pm else None
for n,v in [('D','DejaVuSans'),('B','DejaVuSans-Bold'),('M','DejaVuSansMono')]: pdfmetrics.registerFont(TTFont(n,f'/usr/share/fonts/truetype/dejavu/{v}.ttf'))
OUT=Path(os.getenv('REPORT_OUT','/tmp/Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf'))
W,H=landscape(A4); L=32; R=W-32; CW=R-L; GAP=18; C=(CW-GAP)/2; NAVY='#102B42'; TEAL='#007F82'; INK='#243B4A'; MUTED='#567180'; PALE='#EAF5F5'; LINE='#D4E1E4'; WHITE='#FFFFFF'; AMBER='#B66A25'
c=canvas.Canvas(str(OUT),pagesize=(W,H));c.setTitle('RISC-V | Open-source ASIC & FPGA timing optimization');c.setAuthor('Omar Islam')
def t(x,y,s,size=10,font='D',col=INK):
 c.setFont(font,size);c.setFillColor(HexColor(col));c.drawString(x,H-y,str(s))
def rect(x,y,w,h,fill=PALE,rad=5):
 c.setFillColor(HexColor(fill));c.roundRect(x,H-y-h,w,h,rad,fill=1,stroke=0)
def p(x,y,s,w,size=9,lead=13,col=INK,font='D'):
 for line in simpleSplit(str(s),font,size,w):t(x,y,line,size,font,col);y+=lead
 return y
def head(n,title,subtitle):
 c.setFillColor(HexColor(TEAL));c.rect(0,H-7,W,7,fill=1,stroke=0)
 t(L,24,'NANENG 501/439   |   ADVANCED DIGITAL ASIC DESIGN',8,'B',MUTED);t(R-126,24,'24 DECEMBER 2026',8,'B',MUTED)
 t(L,54,title,24,'B',NAVY);t(L,72,subtitle,9,'D',MUTED)
 c.setStrokeColor(HexColor(TEAL));c.line(L,H-83,R,H-83)
def foot(n):
 c.setStrokeColor(HexColor(LINE));c.line(L,29,R,29)
 t(L,H-12,'Omar Islam  |  [student ID removed]  |  Independent educational RV32I implementation',7.5,'D',MUTED)
 t(R-25,H-12,f'{n}/5',8,'B',MUTED);c.showPage()
def sec(x,y,s):t(x,y,s,13,'B',NAVY);return y+18
def table(x,y,heads,rows,widths,size=8.3):
 for i,row in enumerate([heads]+rows):
  ss=[simpleSplit(str(v),('B' if i==0 else 'D'),size,w-13) for v,w in zip(row,widths)]
  h=max(21,max(len(l) for l in ss)*(size+3)+8)
  c.setFillColor(HexColor(NAVY if i==0 else PALE if i%2 else WHITE));c.rect(x,H-y-h,sum(widths),h,fill=1,stroke=0)
  xx=x
  for w,ls in zip(widths,ss):
   for k,l in enumerate(ls):t(xx+6,y+size+4+k*(size+3),l,size,'B' if i==0 else 'D',WHITE if i==0 else INK)
   xx+=w
  y+=h
 return y+10
def box(x,y,w,label,s,size=8.8):
 ls=simpleSplit(str(s),'D',size,w-22);h=29+len(ls)*12
 rect(x,y,w,h);t(x+11,y+16,label,10,'B',TEAL)
 for i,l in enumerate(ls):t(x+11,y+31+i*12,l,size)
 return y+h+9
def code(x,y,w,lines,size=8):
 h=12+len(lines)*12;rect(x,y,w,h,NAVY)
 for i,l in enumerate(lines):t(x+10,y+13+i*12,l,size,'M',WHITE)
 return y+h+10
def card(x,y,w,label,val,detail):
 rect(x,y,w,81);t(x+12,y+18,label,9,'B',MUTED);t(x+12,y+45,val,25,'B',TEAL);p(x+12,y+62,detail,w-24,8.3,11)
def pic(path,x,y,w,h):
 im=Image.open(path).convert('RGB');im.thumbnail((500,500) if w<110 else (1400,1400));buf=io.BytesIO();im.save(buf,format='JPEG',quality=93,subsampling=0);buf.seek(0)
 c.drawImage(ImageReader(buf),x,H-y-h,width=w,height=h,preserveAspectRatio=True,anchor='c',mask='auto')
def bar(x,y,w,label,value,ref,col=TEAL):
 t(x,y,label,8.6,'B');t(x+w-85,y,f'{value:.2f}',9,'B',col)
 c.setFillColor(HexColor(PALE));c.roundRect(x,H-y-18,w,9,3,fill=1,stroke=0)
 c.setFillColor(HexColor(col));c.roundRect(x,H-y-18,max(4,w*value/ref),9,3,fill=1,stroke=0)
# PAGE 1
head(1,'RISC-V  |  ASIC vs FPGA','Timing optimization research: native post-route evidence and reproducible results')
w=(CW-24)/3; card(L,98,w,'ASIC NANGATE45',f'{peak/1000:.3f} GHz','Nangate45 TT • both native DRC checks PASS')
card(L+w+12,98,w,'FPGA ROUTED (-1)',f'{fmax:.2f} MHz',(f'XC7Z020 • strict {alt["constraint"]:.0f} MHz PASS on alternate route' if alt else f'XC7Z020 • strict {fstrict} MHz PASS; exact replay'))
card(L+2*(w+12),98,w,'ASAP7 OUTPUT ECO', '2.538 GHz','Fresh route TT; actual SS 2.281 GHz')
y=sec(L,204,'1. Selected implementations')
y=table(L,y,['Selection','Clock','CPI','Est. MIPS'],[
['Nangate45 timing maximum',f'{peak} MHz',f'{cycles/1563:.2f}',f'{peak*1563/cycles:.2f}'],
['ASAP7 timing maximum','2538 MHz',f'{17628/1563:.2f}',f'{2538*1563/17628:.2f}'],
['ASIC SplitMem reference','747 MHz','4.04','184.96'],
['FPGA timing maximum',f'{fmax:.2f} MHz',f'{fcycles/1563:.2f}',f'{fmax*1563/fcycles:.2f}'],
['FPGA throughput reference','116.23 MHz','3.04','38.24']], [C*.45,C*.21,C*.15,C*.19],8.4)
y=box(L,y,C,'Architecture','Four-bit carry pipeline; registered bank preselect; staged arithmetic; output FF cloning, internal control clones, local clock branches, inactive scan/async FFs, and NOR fusion.')
y=p(L,y,'Scope: common educational RV32I instruction subset, not full ISA certification or original commercial core.',C,8.8,12)
x=L+C+GAP;y=sec(x,204,'2. Clock versus throughput')
bar(x,y+3,C,'Nangate45 maximum clock (MHz)',peak,peak);bar(x,y+37,C,'SplitMem reference (MHz)',747,peak,MUTED)
bar(x,y+79,C,'Nangate45 maximum (estimated MIPS)',peak*1563/cycles,max(peak*1563/cycles,184.96));bar(x,y+113,C,'SplitMem (estimated MIPS)',184.96,max(peak*1563/cycles,184.96),MUTED)
y=box(x,y+144,C,'Interpretation','The design runs a deeper pipeline at the highest clock. CPI rises; workload throughput is measured separately from maximum clock. FPGA routing dominates the critical path.')
y=p(x,y,'No physical board measurement, fabricated die, or foundry signoff is claimed.',C,9,12)
# Key optimizations, concise native facts.
rect(L,454,CW,76)
t(L+12,472,'Optimization highlights',11,'B',TEAL)
p(L+12,488,'ASIC: local clock groups, control clones, inactive scan/async FFs, NOR fusion, input sizing. Predictive ASAP7: 2.538 GHz after two additional leaf drive changes. Fresh detailed route and exact replay; all 172 pins fixed. Hold +3.385 ps.',C-8,8.7,12)
p(L+C+GAP,488,'FPGA -1: speculative capture within FETCH/MEM; state still gated by handshake. Timing-driven placement and route. +10.69% vs 177.53 MHz.'+(f' Separate -3 speed-grade model: {g3["mhz"]:.2f} MHz.' if g3 else ''),C-12,8.7,12)
foot(1)
# PAGE 2
head(2,'ASIC  |  Libraries and physical flow','NangateOpenCellLibrary / FreePDK45 • same clock, I/O delays, loads and die; 19 output pin locations changed')
y=sec(L,104,'1. Open-source implementation stack')
y=table(L,y,['Tool / technology','Role'],[
['Yosys 0.72+34 + ABC','RTL elaboration, logic optimization, mapped standard cells.'],
['OpenROAD 2.0-17598','Floorplan, placement, CTS, optimization and detailed route.'],
['OpenSTA / OpenRCX','Setup and hold checks; RC extraction and SPEF.'],
['Nangate45 typical.lib','TT timing/power models, 45 nm education library.'],
['Tech LEF / macro LEF','Technology rules, layers, tracks, cell pin and geometry.'],
['Icarus Verilog','RTL and final technology-mapped functional simulation.']], [C*.40,C*.60],8.1)
y=box(L,y,C,'Native data / pin geometry','OpenDB, gate-level Verilog, SPEF, SDC, DRT and STA reports are preserved in the data ZIP. 19 output sites moved; all 172 logical ports retained, no fixed package pinout. Technology hashes identify the source files.')
y=p(L,y,'Allowed signal M2–M8, clock M3–M8; actual DEF uses M1–M6. 50 ps uncertainty; input/output delays 0.20 ns max / 0.08 ns min.',C,8.6,12)
y=p(L,y+5,'The fixed output budget alone is 250 ps; a 100 ps (10 GHz) system clock cannot satisfy it even with zero data-path delay.',C,8.4,11.5,col=MUTED)
if asap:
 y+=3;t(L,y,'Separate ASAP7 predictive 7 nm timing',11,'B',TEAL)
 pic(phydir/'asap7_margin_resize_native_route.png',L,y+7,95,95)
 p(L+104,y+14,'2,538 MHz after two additional clock-leaf drive changes and fresh routing. Independent exact reroute/RCX replay. Setup +0.079 ps / hold +3.385 ps, TNS 0; native DRT and supplemental DRC 0. 50,016 mapped values PASS; scoped VT.AUX.2 zero. No full signoff or silicon.',C-105,8.1,10.7)
 t(L,y+112,'Native OpenROAD layout',7.5,'D',MUTED)

x=L+C+GAP; y=sec(x,104,'2. RTL to physically checked result')
steps=[('01  Synthesis','RV32I subset → mapped gate netlist'),('02  Floorplan','250 × 250 µm die; optimized 19 output sites; same tracks/inputs'),('03  Place / CTS','Timing-driven placement; propagated clocks'),('04  Global routing','Setup/hold repair; congestion-aware routing'),('05  Detailed routing','Native DRT rules and connectivity check'),('06  Extraction / STA','OpenRCX SPEF + OpenSTA electrical and timing')]
for i,(label,desc) in enumerate(steps):
 xx=x+(i%2)*(C/2+3);yy=y+(i//2)*58;ww=C/2-4;rect(xx,yy,ww,51);t(xx+7,yy+15,label,9,'B',TEAL);p(xx+7,yy+29,desc,ww-14,7.8,10)
y+=181;t(x,y,'3. Actual mapped simulation waveform',12,'B',NAVY);pic(D/'native_sim_waveform.png',x,y+12,C,130)
p(x,y+155,'Icarus VCD from the selected mapped netlist; functional cycle trace, not a 2 GHz oscilloscope measurement.',C,8.1,11.2,col=MUTED)
if fill:
 txt=f'{fill["peak"]} MHz with {fill["fillers"]:,} fillers and both native DRC checks at 0; setup {fill["setup_ps"]:+.3f} ps / hold {fill["hold_ps"]:+.3f} ps. KLayout (129 categories) {fill["gds_total"]} stock-cell marker; {fill["gds_top"]} top-level. ' 
 if clean:txt+=f'Alternative {clean["peak"]} MHz DFFRS-only: setup {clean["setup_ps"]:+.3f} ps, hold {clean["hold_ps"]:+.3f} ps; native DRC/KLayout 0. ' 
 txt+='No foundry LVS, PDN, MCMM or silicon measurement.'
 box(x,y+180,C,'Filler-aware routing and GDS audit',txt,8.1)
foot(2)
# PAGE 3
head(3,'ASIC  |  Physical timing and acceptance','Native OpenROAD views from the selected ODB + extracted SPEF; educational TT/SS models')
iw=246; pic(D/'native_timing_cone.png',L,98,iw,246);pic(hdir/'asap7_hold12_native_detail.png',L+iw+10,98,iw,246)
t(L,357,'Nangate45 native critical-path cone',9,'B',TEAL);t(L+iw+10,357,'ASAP7 hold12 native FF view',9,'B',TEAL)
p(L,373,'Native tool viewports from selected OpenDB; not reconstructed illustrations.',iw*2+10,8.4,11,col=MUTED)
y=sec(L,407,'Extracted timing boundary (separate libraries)')
y=table(L,y,['Clock','Setup WNS','Hold WNS','Outcome'],[
['1000 MHz',f"{E['target1000'][1]*1000:+.3f} ps",f"{E['target1000'][2]*1000:+.3f} ps",'PASS / TNS 0'],
[f'{peak} MHz',f"{E['setup']*1000:+.3f} ps",f"{E['hold']*1000:+.3f} ps",'PASS / TNS 0'],
[f'{peak+1} MHz',f"{E['next_fail'][1]*1000:+.3f} ps",f"{E['next_fail'][2]*1000:+.3f} ps",'Boundary FAIL'],
['ASAP7 2538 MHz','+0.079 ps','+3.385 ps','Fresh DRT 0 / TNS 0'],
['ASAP7 2539 MHz','-0.076 ps','+3.385 ps','Boundary FAIL']], [125,125,125,127],8.2)
x=L+iw*2+26; ww=R-x; y=sec(x,104,'Nangate45 acceptance gates')
y=table(x,y,['Check','Result'],[
['Setup WNS',f"{E['setup']*1000:+.3f} ps"],
['Hold WNS',f"{E['hold']*1000:+.3f} ps"],
['Total negative slack','0'],
['Detailed DRT','0 violations'],
['Supplemental LEF DRC','0 markers'],
['Max cap/slew/pulse','0 violations'],
['Cell area',f"{E['area']:,.0f} µm²"]],[ww*.53,ww*.47],8.2)
y=box(x,y,ww,'Exact critical path',f'{start} → {end}. Clock period {1000/peak:.6f} ns.',8.5)
y=box(x,y,ww,'Parasitic coverage',f"{E['unannotated']:,} unloaded drivers proven; zero partial. Two aligned address bits and {E.get('inactive_scan_count',0)} scan inputs tied to 0; {E.get('inactive_async_count',0)} inactive async inputs tied to 1.",8.5)
y=p(x,y,'Selected unfilled ODB: both native checks clean. Independently routed filled companion on p.2. No foundry signoff/LVS.',ww,8.4,11,col=MUTED)
# Actual native and independently replayed artificial timing stress, not PVT.
marg=json.loads(Path(os.environ['CORNER_EVIDENCE']).read_text())
assert marg['artificial_stress_mhz']==2518 and marg['nominal_mhz']==2536
xpass={'setup_ps':marg['artificial_stress_setup_ps'],'hold_ps':marg['artificial_stress_hold_ps']};xfail={'setup_ps':-0.132186}
box(x,y+4,ww,'ASAP7 margin optimization',f"Same fresh peak route: artificial ±2% cell/net delay 2,520 MHz setup +0.014 / hold +0.993 ps PASS; 2,521 fails setup. Prior 2,518 MHz separate margin companion retained. Separate hold-buffer route: same TT/SS peaks; FF worst −9.027 ps. Diagnostic, not full PVT/MCMM.",8.0)
foot(3)
# PAGE 4
head(4,'FPGA  |  Native implementation and timing','XC7Z020CLG400-1 • Yosys synth_xilinx + openXC7 / nextpnr-xilinx')
y=sec(L,104,'1. Open-source target and verification')
y=table(L,y,['Step','Native implementation'],[
['RTL mapping','Yosys synth_xilinx; bank preselect, XC7 LUTs and FFs.'],
['Place + route','nextpnr-xilinx, fixed XDC, strict target SDC, timing-driven rip-up and slack ordering.'],
['Timing audit','All setup endpoints covered; no missing FF timing points.'],
['Native format','Routed JSON and exact FASM; mapped wrapper simulated.']], [C*.32,C*.68],8.4)
y=sec(L,y+4,'2. Native tool timing log')
y=code(L,y,C,[f'nextpnr strict target {fstrict} MHz | seed 2 / timing weight 45',native_line,'Clock is reported as clk.','Program finished normally.'],8.1)
y=p(L,y,'Native tool output. Strict 196 MHz route and independent replay have byte-identical FASM and SDF. Same netlist and fixed XDC.',C,8.9,12)
if alt:
 y=box(L,y+7,C,'Higher strict clock constraint (separate route)',f'{alt["constraint"]:.3f} MHz strict PASS; actual native maximum {alt["mhz"]:.4f} MHz. Independent reroute produced the exact same FASM. Congestion multiplier 1.5; 4,422 timing points covered. The 190.91 MHz peak above is a different routed design.')

if g3:
 y=box(L,y+7,C,'Separate -3 speed-grade timing model',f'{g3["mhz"]:.2f} MHz native internal maximum; strict {g3["constraint"]:.3f} MHz PASS. Earlier bankselect implementation; 4,422 setup points, exact FASM/SDF replay. Nextpnr scales the X-Ray family timing arcs (0.736 factor); not a same-grade optimization or measured board clock.',8.4)

x=L+C+GAP;y=sec(x,104,'3. Best routed result')
y=table(x,y,['Metric','Native result'],[
['Internal maximum frequency',f'{fmax:.4f} MHz'],
['Strict target',f'{fp["constraint"]:.3f} MHz PASS'],
['LUT / FF',f'{fp["utilization"]["SLICE_LUTX"]:,} / {fp["ff"]:,}'],
['CARRY4 / pads',f'{fp["utilization"]["CARRY4"]} / {fp["pads"]}'],
['FF setup timing points',f'{fp["ff_observed"]:,} / {fp["ff_expected"]:,}'],
['Workload',f'1,563 retired / {fcycles:,} cycles'],
['Estimated MIPS',f'{fmax*1563/fcycles:.2f}']],[C*.50,C*.50],8.4)
y=sec(x,y+6,'4. Critical path delay')
c.setFillColor(HexColor(TEAL));c.rect(x,H-y-19,C*logic/(logic+routing),18,fill=1,stroke=0);c.setFillColor(HexColor(NAVY));c.rect(x+C*logic/(logic+routing),H-y-19,C*routing/(logic+routing),18,fill=1,stroke=0)
t(x,y+34,f'Logic {logic:.2f} ns',8.5,'B',TEAL);t(x+max(90,C*logic/(logic+routing)+10),y+34,f'Routing {routing:.2f} ns ({routing/(logic+routing)*100:.1f}%)',8.5,'B',NAVY)
y=p(x,y+53,'Path: state[2] → three LUTs → destination FF D pin. No board clock or external timing measurement is claimed.',C,8.7,12)
if os.getenv('FPGA_SDF_JSON'):
 sd=json.loads(Path(os.environ['FPGA_SDF_JSON']).read_text())
 y=box(x,y+4,C,'Native SDF cross-check',f"Exact routed FASM replay; four routing arcs: 2,311 + 815 + 1,093 + 20 ps. Full path {sd['report_total_ps']/1000:.3f} ns → {sd['computed_MHz']:.6f} MHz. SDF is included; not a timed functional or board test.",8.3)
foot(4)
# PAGE 5
head(5,'Verification  |  Reproducibility','All supporting source, native results, reports, figures and replay scripts bundled in one ZIP')
y=sec(L,104,'1. Functional and physical acceptance')
y=table(L,y,['Verification','Outcome'],[
['RTL reference vectors','1,563 × 32 = 50,016 expected register values; PASS'],
['Independent RTL test','10,063 × 32 = 322,016 values; PASS'],
['Protocol and reset','20,000-cycle miter; SAT arithmetic and directed reset; PASS'],
['Equivalent FF/logic checks',f'65,536 samples; {E.get("inactive_scan_count",0)} scan + {E.get("inactive_async_count",0)} async tie pins; PASS'],
['Final mapped ASIC',f'1,563 retirements / {cycles:,} cycles; ASAP7 output/clock ECO 50,016 values / 17,628 cycles PASS'],
['Final mapped FPGA','1,563 retirements / 50,016 architectural register values; PASS'],
['ASIC / FPGA native replay','Extracted timing, supplemental DRC 0 / exact FASM; PASS']], [C*.45,C*.55],8.0)
y=sec(L,y+7,'2. Comparable ASIC PPA')
y=table(L,y,['Variant','Clock','Area (µm²)','Power*'],[
['SplitMem','747 MHz','18,269','6.40 mW'],
['Timing maximum',f'{peak} MHz',f'{E["area"]:,.0f}',f'{power:.2f} mW' if power else 'n/a']],[C*.34,C*.20,C*.24,C*.22],8.1)
y=p(L,y,'*Vectorless OpenSTA at common 300 MHz, TT, activity 0.1, duty 0.5. Not measured power; FPGA power unavailable.',C,8.5,11.5,col=MUTED)
co=json.loads(Path(os.environ['CORNER_EVIDENCE']).read_text())
assert co['ss_mhz']==2277 and not co['ff_hold_closed']
box(L,y+1,C,'Actual corner validation (separate routes)',f"Peak route SS 2,281 MHz PASS; 2,282 fails. New 12-buffer hold companion also TT 2,538 / SS 2,281 MHz, FF worst {hold12['ff_hold']['worst_ps']:+.3f} ps; 265→253 failing endpoints, aggregate −968.609→−851.876 ps. Same-route artificial stress 2,519 MHz PASS; peak route stress 2,520 retained. FF hold open; no full MCMM/silicon.",8.2)
x=L+C+GAP;y=sec(x,104,'3. Data ZIP / exact identifiers')
y=table(x,y,['Artifact','SHA-256 prefix'],[
['ASIC native archive',ah[:24]],
['ASIC OpenDB',E['sha256']['carry1000.odb'][:24]],
['ASIC extracted SPEF',E['sha256']['carry1000.spef'][:24]],
['ASAP7 peak OpenDB',physical['native_sha256']['routed.odb'][:24]],
['ASAP7 peak SPEF',physical['native_sha256']['routed.spef'][:24]],
['FPGA mapped JSON',fa[:24]],
['FPGA exact FASM',fh[:24]]]+([['FPGA native SDF','4c6fb70f4e8b7068675f5fb9']] if os.getenv('FPGA_SDF_JSON') else [])+([['190 MHz alternate FASM',alt_hash[:24]]] if alt else [])+([['-3 model FASM',g3sha[:24]]] if g3 else []),[C*.47,C*.53],8.0)
y=box(x,y,C,'Reproduce','Open README.md and run the verification scripts against matching open-source tool versions. For fresh ASAP7 route replay_margin_resize_2538.sh; hold companion replay_hold12_2538.sh; FPGA replay_fpga196.sh. Manifest: SHA-256 of each file. Native results and research trials are separated.')
y=box(x,y,C,'Conclusion',f'Highest comparable Nangate45 extracted ASIC clock: {peak/1000:.3f} GHz. Comparable FPGA -1 clock: {fmax:.2f} MHz.'+(f' Separate route passes strict {alt["constraint"]:.3f} MHz.' if alt else '')+(f' Separate -3 scaled model: {g3["mhz"]:.2f} MHz.' if g3 else '')+(f' ASAP7 2.538 GHz TT and 2.281 GHz SS fresh detailed route, exact replay. Same route: 2.520 GHz artificial ±2% stress. Separate hold12 route retains TT/SS peaks, FF hold 253 endpoints; not closed. No full MCMM/LVS or foundry signoff.' if asap else '')+' Preserve physical and functional acceptance before reporting higher numbers.')
p(x,y,'References: RISC-V ISA; Yosys; OpenROAD; Nangate45; ASAP7; openXC7; nextpnr.',C,8.3,11,col=MUTED)
foot(5)
c.save(); print(OUT,OUT.stat().st_size)
