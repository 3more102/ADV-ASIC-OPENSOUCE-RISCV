from pathlib import Path
import re,json,statistics,hashlib,collections,os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
W,H=A4;X=36;R=W-36;WW=R-X;O=Path('cumulative_output');O.mkdir(exist_ok=True)
for n,f in [('D','DejaVuSans'),('DB','DejaVuSans-Bold')]:pdfmetrics.registerFont(TTFont(n,f'/usr/share/fonts/truetype/dejavu/{f}.ttf'))
NAVY='#14364B';TEAL='#007F83';GREY='#526A7B';PALE='#EAF4F5';RED='#B04742';WHITE='#FFFFFF'
orig=json.load(open('summary.json'))['variants'];names={'splitmem':'Split memory','ungated':'Decouple valid','shiftpipe':'Split shift','unified_shift':'Unified shifter','unified_nowide':'Unified, no wide LUT','shiftfront':'Operand precompute','pcfront':'PC target precompute'}
cycles={'splitmem':6313,'ungated':5907,'shiftpipe':6012,'unified_shift':5907,'unified_nowide':5907,'shiftfront':5907,'pcfront':5907}
new={}
for v in names:
 items=[]
 for p in sorted(Path(v).glob('tune*')):
  j=json.load(open(p/'audit.json'));assert j['timing_complete_internal'];items.append((p,j))
 assert len(items)==3
 best=max(items,key=lambda q:q[1]['mhz']);new[v]={'median':statistics.median(x[1]['mhz'] for x in items),'best':best[1]['mhz'],'best_path':best[0],'best_audit':best[1],'seeds':[a['mhz'] for _,a in items], 'cycles':cycles[v]}
win=max(new,key=lambda v:new[v]['best']);b=new[win];fp_peak=b['best'];assert win=='pcfront' and fp_peak>135
# strict audit gate
strict=[]
for v in names:
 for p in Path(v).glob('strict*'):
  if (p/'native_status').exists():strict.append((v,p,int((p/'native_status').read_text().strip())))
strict_w=[x for x in strict if x[0]==win and x[2]==0]
assert strict_w
strict_num=max(int(re.search(r'target(\d+)',p.name).group(1)) for _,p,_ in strict_w)
strict_audited=sum((p/'audit.json').exists() for _,p,exitcode in strict if exitcode==0)
# Exact ASIC verified remains Fast ECO; optionally fill from accepted, independently audited new route evidence file.
asic={'peak':585,'setup':.001440,'hold':.018247,'area':17834,'name':'Fast + ECO','drc':0,'electrical':0,'setup300':1.625371,'hold300':.018247}
GHZ=Path(os.environ.get('GHZ_DIR','/tmp/riscv-carry/clone_eco')); extra_asic=GHZ/'accepted_fine.json'; extra=json.loads(extra_asic.read_text()); assert extra['accepted'] and extra['peak']>1204
cc=extra['cycles']; label=os.environ.get('GHZ_LABEL','Pipelined high-speed core'); arch_desc=os.environ.get('GHZ_ARCH','Registered arithmetic and operand/control precompute'); archive_sha=os.environ['GHZ_ARCHIVE_SHA']; drt=[int(x) for x in re.findall(r'Completing 100% with (\d+) violations', (GHZ/'carry1000.log').read_text())]; assert drt and drt[-1]==0; drtline=' → '.join(map(str,drt)); prog=os.environ.get('GHZ_PROGRAM','206');
if extra and extra.get('accepted') and extra['peak']>asic['peak']:asic=extra

def glob_stats(v):
 p=Path(v,'joint.global.cycle3.freq.log');rr=[tuple(map(float,x)) for x in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',p.read_text())];return max([x for x in rr if min(x[1:3])>=0 and x[3]==0],key=lambda x:x[0])
gs=glob_stats('splitmem');gu=glob_stats('ungated')
# Update ASIC chart and native geometry from accepted latest ECO.
if extra and extra.get('accepted'):
 from matplotlib.collections import PatchCollection
 from matplotlib.patches import Rectangle
 import csv
 rows=extra['rows'];fig,ax=plt.subplots(figsize=(7,2.5));ax.plot([r[0] for r in rows],[r[1]*1000 for r in rows],'o-',color='#037D80',label='Timing ECO setup');ax.plot([r[0] for r in rows],[r[2]*1000 for r in rows],'s-',color='#316FA3',label='Timing ECO hold');ax.axhline(0,lw=.8,color='black');ax.axvline(extra['peak'],ls='--',color='#C47537');ax.set(xlabel='Clock target (MHz)',ylabel='Worst slack (ps)');ax.legend(loc='lower left',fontsize=7);fig.tight_layout();fig.savefig(O/'splitmem_freq_final.png',dpi=150);plt.close(fig)
 fig,axs=plt.subplots(1,2,figsize=(7,2.75));
 for ax,p,title in zip(axs,[Path('fast/eco_retry/electrical_eco_layout.csv'),GHZ/'carry1000_layout.csv'],['Fast ECO: 585 MHz',f'Carry pipeline: {asic["peak"]} MHz']):
  rows=list(csv.DictReader(p.open()));rects=[];colors=[]
  for r in rows:
   x,y,x2,y2=[int(r[k])/2000 for k in ('xmin','ymin','xmax','ymax')];rects.append(Rectangle((x,y),x2-x,y2-y));colors.append('#BE664F' if 'BUF' in r['master'] else '#3E89A4' if 'DFF' in r['master'] else '#A5C0BB')
  ax.add_collection(PatchCollection(rects,facecolors=colors,edgecolor='none'));ax.set_xlim(0,250);ax.set_ylim(0,250);ax.set_aspect('equal');ax.set_title(title,fontsize=9);ax.set_xlabel('x (µm)');ax.set_ylabel('y (µm)')
 fig.tight_layout();fig.savefig(O/'splitmem_layout_final.png',dpi=150);plt.close(fig)
# Draw measured/actual data, never depict screenshots from invented UI.
plt.style.use('seaborn-v0_8-whitegrid');fig,ax=plt.subplots(figsize=(7,2.65));ids=['base','opt','fused','lazy','decode','commit','fast','lean']+list(names)
med=[orig[v]['fpga']['median'] if v in orig else new[v]['median'] for v in ids];best=[orig[v]['fpga']['best_any'] if v in orig else new[v]['best'] for v in ids];labs=['Base','Read','Fused','Lazy','Predecode','Commit','Fast','Lean','Split memory','Decouple','Split shift','Unified','No wide LUT','Operand front','PC front'];xx=range(len(ids));ax.bar(xx,med,color='#8DB6C1',label='3-seed median');ax.scatter(xx,best,color='#D67D35',marker='D',s=24,label='Best tested');ax.axhline(100,color='#9C4144',linestyle='--',lw=.9);ax.set_xticks(list(xx),labs,rotation=31,ha='right',fontsize=7);ax.set_ylabel('MHz');ax.legend(fontsize=7,loc='upper left');ax.set_ylim(0,140);fig.tight_layout();fig.savefig(O/'fpga_overview3.png',dpi=155);plt.close(fig)
# Physical critical path coordinates (nextpnr output) with routing segment lengths.
fig,axs=plt.subplots(1,2,figsize=(7,2.55));
for ax,(p,label) in zip(axs,[(Path('fast/tune5_w10'),'Fast: 118.55 MHz'),(b['best_path'],f'PC target precompute: {fp_peak:.2f} MHz')]):
 j=json.load(open(p/'report.json'));trace=j['critical_paths'][0]['path'];loc=[trace[0]['from']['loc']]+[e['to']['loc'] for e in trace];ax.plot([x[0] for x in loc],[x[1] for x in loc],'-o',color='#087E90',markersize=3); ax.scatter(*loc[0],s=40,c='#D67D35',label='Launch'); ax.scatter(*loc[-1],s=40,c='#AE354C',marker='s',label='Capture');ax.set_title(label,fontsize=9);ax.set(xlabel='Device grid x',ylabel='Device grid y');ax.legend(fontsize=6);ax.set_aspect('equal',adjustable='datalim')
fig.tight_layout();fig.savefig(O/'fpga_paths3.png',dpi=155);plt.close(fig)
file=O/'Omar_Islam_RISCV_ASIC_FPGA_Project_Report_Rev2.pdf';c=canvas.Canvas(str(file),pagesize=A4);c.setTitle('RISC-V ASIC vs FPGA: timing optimization');c.setAuthor('Omar Islam')
def t(x,y,s,z=9,b=False,col=NAVY):
 c.setFont('DB' if b else 'D',z);c.setFillColor(HexColor(col));c.drawString(x,H-y,str(s))
def para(y,s,z=9,lead=12.3,col=NAVY,x=X,w=WW):
 for l in simpleSplit(s,'D',z,w):t(x,y,l,z,col=col);y+=lead
 return y
def head(p,title,sub):
 c.setFillColor(HexColor(TEAL));c.rect(0,H-8,W,8,fill=1,stroke=0);t(X,30,'NANENG 501/439  |  ADVANCED DIGITAL ASIC DESIGN',8,True,GREY);t(R-85,30,'23 DEC 2026',8,True,GREY);t(X,56,title,23,True);t(X,76,sub,9,col=GREY);c.setStrokeColor(HexColor(TEAL));c.line(X,H-88,R,H-88)
def foot(p):
 c.setStrokeColor(HexColor('#B8CCD3'));c.line(X,H-804,R,H-804);t(X,821,'Omar Islam  |  [student ID omitted]  |  Independent research prototype',7,col=GREY);t(R-24,821,f'{p}/5',8,True,GREY);c.showPage()
def sec(y,s):t(X,y,s,12.5,True);return y+17
def table(y,heads,rows,widths,rh=18,sz=7.6):
 for i,row in enumerate([heads]+rows):
  c.setFillColor(HexColor(NAVY if i==0 else PALE if i%2 else WHITE));c.rect(X,H-y-rh,WW,rh,fill=1,stroke=0);x=X+4
  for val,w in zip(row,widths):t(x,y+rh-5,val,sz,i==0 or x==X+4,WHITE if i==0 else NAVY);x+=w
  y+=rh
 return y+9
def logbox(y,lines):
 c.setFillColor(HexColor('#172E42'));c.roundRect(X,H-y-12*len(lines)-10,WW,12*len(lines)+10,5,fill=1,stroke=0);c.setFont('Courier',7.2);c.setFillColor(HexColor('#F0F4F5'))
 for k,l in enumerate(lines):c.drawString(X+8,H-y-13-12*k,l[:112])
 return y+12*len(lines)+19
def metric(x,y,w,label,num,desc):
 c.setFillColor(HexColor(PALE));c.roundRect(x,H-y-88,w,88,6,fill=1,stroke=0);t(x+8,y+15,label,7.4,True,GREY);t(x+8,y+43,num,20,True,TEAL);para(y+59,desc,7.1,9.2,x=x+8,w=w-16)
def plot(p,y,h):c.drawImage(str(p),X+1,H-y-h,width=WW-2,height=h,mask='auto');return y+h+10
# 1
head(1,'RISC-V: ASIC vs FPGA','Open-source implementation and timing optimization | condensed five-page report')
y=105;y=para(y,'Objective: improve timing with reproducible RTL, physical implementation and verification. The independent RV32I integer processor is compared across more than twenty-six tested RTL configurations, plus mapping configurations, using fixed constraints and the same instruction semantics. These results do not replace historical measurements of the original assigned core.',9.3,12.9)+12
w=(WW-14)/3;metric(X,y,w,'ASIC · EXTRACTED',f"{asic['peak']} MHz",'Single TT corner; setup/hold pass; DRT and electrical violations 0.');metric(X+w+7,y,w,'FPGA · INTERNAL SETUP',f'{fp_peak:.2f} MHz',f'Strict {strict_num} MHz target accepted; actual board untested.');metric(X+2*(w+7),y,w,'ASIC · PREVIOUS GAIN',f'{100*(asic["peak"]/1204-1):.1f}%','vs prior 1.204 GHz extracted result.');y+=110
y=sec(y,'1. Processor architecture')
y=para(y,'32-bit integer register file (x0 fixed zero), PC, ready/valid instruction and memory interface, byte strobes, retirement, sticky illegal/misalignment fault. Supports integer ALU, shifts, branches/jumps, LUI/AUIPC, aligned byte/halfword/word loads/stores; not full RISC-V compliance (no CSR/privilege, interrupt, M/C extensions, MMU/cache).',9,12.1)+10
steps=[('FETCH','Decode, immediate'),('READ / READ2','Banked RF & operand select'),('ARITH / PREFIX','Registered group sum and carry'),('EXEC / MEM','Select result, handle memory'),('COMMIT / WB','Retire, RF write')];cx=[X+i*106 for i in range(5)]
for i,(a,bb) in enumerate(steps):
 c.setFillColor(HexColor(PALE));c.roundRect(cx[i],H-y-50,96,50,5,fill=1,stroke=0);t(cx[i]+5,y+18,a,8,True);para(y+32,bb,6.5,8,x=cx[i]+5,w=88)
 if i<4:c.setStrokeColor(HexColor(TEAL));c.line(cx[i]+96,H-y-25,cx[i]+106,H-y-25)
y+=67;y=para(y,'Fast inserts a writeback/commit stage. SplitMem registers the address before payload validation. DecoupleValid removes illegal-opcode gating from payload data without asserting mem_valid on invalid operations. UnifiedShift shares one right barrel shifter. Operand precompute registers complemented adder RHS and shift orientation in FETCH, reducing EXEC logic depth. PC-front also precomputes PC+4 and direct branch/jump targets. The selected timing-extreme design uses '+arch_desc+'.',9,12.3)+11
y=sec(y,'2. Target and methodology')
y=table(y,['Platform','Native flow','Constraint / interpretation'],[['ASIC','Yosys → OpenROAD / OpenSTA / OpenRCX','Nangate45 TT; 300 MHz common, 0.05 ns uncertainty'],['FPGA','Yosys → openXC7 / nextpnr','XC7Z020CLG400-1, 100 MHz common, same 78 pins'],['Verification','Icarus + independent vectors, native SAT','Same workload, seeded routes, exact hashes, no false paths']],[70,190,263],rh=20,sz=7.3)
y=para(y,'Main conclusion: clock frequency and workload throughput are separate. Current highest FPGA clock is not necessarily the highest MIPS. Compare only like-for-like pin assignments, route coverage and clock constraints; ASIC extracted results are distinct from global-route estimates.',8.5,11.7)+14
y=sec(y,'3. Final optimization choices')
y=table(y,['Priority','Selected implementation','Evidence'],[['ASIC clock',label,f'{asic["peak"]} MHz; {asic["peak"]+1} MHz rejected'],['FPGA clock','PC target precompute, no wide LUT','135.61 MHz observed; strict 135 MHz passes'],['FPGA throughput','Lean-PC-front (direct write)','38.24 est. MIPS; strict 116 MHz passes']],[91,198,234],rh=21,sz=7.3)
y=para(y,'The ASIC 300 MHz requirement allows only 3.33 ns per cycle, versus 10 ns at FPGA 100 MHz; architecture and platform differ, so the period ratio is not a direct technology speedup.',8.3,11.1);foot(1)
#2
head(2,'ASIC physical timing','OpenROAD · Nangate45 TT / fixed 250 × 250 µm die, 172 assigned pins')
y=105;y=para(y,'Synthesis, tie mapping, floorplan, placement, CTS, global route, setup/hold repair, detailed route, and OpenRCX SPEF extraction. Comparison uses identical common SDC (max/min I/O delays 0.20/0.08 ns). New SplitMem and DecoupleValid pin placement SHA-256 matches Fast.',8.9,12.1)+10
y=table(y,['Candidate','Setup / hold at 300 MHz (ns)','Max tested','Decision'],[['Baseline (global)','+0.588447 / +0.019634','350 MHz','Estimate only'],['Fused read (global)','+1.371880 / +0.019243','500 MHz','Estimate only'],['Fast (global)','+1.615527 / +0.019343','575 MHz','Estimate only'],['SplitMem (global)','+1.753074 / +0.015673',f'{gs[0]:.0f} MHz','Estimate only'],['DecoupleValid (global)','+1.564030 / +0.018143',f'{gu[0]:.0f} MHz','Estimate only'],['Fast (routed, before ECO)','+1.618169 / +0.019078','583 MHz','1 max-cap violation'],['Fast + ECO (extracted)','+1.625371 / +0.018247','585 MHz','DRT + electrical PASS'],['SplitMem ECO (extracted)','+1.772521 / +0.015064','640 MHz','DRT + electrical PASS']],[146,162,91,124],rh=19,sz=7.4)
if extra:
 y=para(y,f"{label} extracted: {extra['peak']} MHz checked, setup {extra['setup']:+.6f} ns, hold {extra['hold']:+.6f} ns; DRT {extra['drc']}; electrical {extra['electrical']}; {'accepted' if extra['accepted'] else 'not accepted'}. See selected headline.",8.6,11.2)+4
else:y=para(y,'SplitMem native detailed route is a candidate, not an accepted extracted result in this revision. Its 632 MHz global estimate is not closure.',8.6,11.2,col=RED)+4
y=sec(y,'Electrical ECO · latest extracted closure checks')
y=table(y,['At peak','Carry clone 1204 MHz',f'New route {asic["peak"]} MHz'],[['Setup WNS','+0.575 ps',f"{asic['setup']*1000:+.3f} ps"],['Hold WNS','+24.528 ps',f"{asic['hold']*1000:+.3f} ps"],['Setup TNS','0','0'],['Internal route / electrical','0 / 0','0 / 0'],['Cell area','22,435 µm²',f"{asic['area']:,.0f} µm² ({100*(asic['area']/22435-1):+.2f}%)"]],[172,175,176],rh=17)
y=plot(O/'splitmem_freq_final.png',y,140)
y=logbox(y,[f'Native detailed route DRC progress: {drtline}', 'Negative control 1 THz: setup -0.828990 ns on preceding 1204 MHz ODB', f'1000 MHz setup {asic["target1000"][1]:+.6f} ns; hold {asic["target1000"][2]:+.6f} ns; TNS 0', f'{asic["peak"]} MHz setup {asic["setup"]:+.6f} ns; {asic["peak"]+1} MHz fails {asic["next_fail"][1]:+.6f} ns'])
y=para(y,'Coverage: every unannotated driver independently proven physically unloaded; zero partial. Two untimed outputs tied to logic zero. 1 GHz passes with substantial extracted setup margin. Highest frequency is near-limit, not signoff; TT only; external DRC/LVS/MCMM not tested.',8.1,10.5);foot(2)
#3
head(3,'FPGA physical timing','XC7Z020CLG400-1 | registered wrapper, matched pins and 100 MHz placement target')
y=105;y=table(y,['Variant','3-seed median','Best MHz','CPI','Best MIPS*'],[[orig[v]['name'],f'{orig[v]["fpga"]["median"]:.2f}',f'{orig[v]["fpga"]["best_any"]:.2f}',f'{orig[v]["cpi"]:.2f}',f'{orig[v]["fpga"]["throughput_mips_at_best"]:.2f}'] for v in orig]+[[names[v],f'{new[v]["median"]:.2f}',f'{new[v]["best"]:.2f}',f'{cycles[v]/1563:.2f}',f'{new[v]["best"]*1563/cycles[v]:.2f}'] for v in names],[174,100,85,70,94],rh=15.5,sz=7.2)
y=plot(O/'fpga_overview3.png',y,150)
y=para(y,f'*Estimated MIPS = tested clock × retired instructions / measured vector cycles. Highest estimated throughput: Lean-PC-front 38.24 MIPS at 116.23 MHz vs prior 36.21 (+5.6%). The highest internal clock {fp_peak:.3f} MHz reaches {fp_peak*1563/cycles[win]:.2f} MIPS on this workload. No measured board throughput.',8.6,11.7)+9
y=sec(y,'Strict native replay and resource cost')
y=table(y,['Route','Native target','Actual Fmax','Status'],[['Fast seed 5','115 MHz','118.554 MHz','PASS'],['No-wide-LUT seed 3','122 MHz','122.489 MHz','PASS'],['Operand front seed 3','127 MHz','127.861 MHz','PASS'],['Operand front seed 3','128 MHz','127.861 MHz','FAIL'],['PC front seed 3','135 MHz','135.612 MHz','PASS'],['PC front seed 3','136 MHz','135.612 MHz','FAIL']],[176,113,121,113],rh=15.5,sz=7.6)
y=para(y,f'PC-front: {b["best_audit"]["utilization"]["SLICE_LUTX"]} LUT / {b["best_audit"]["utilization"]["SLICE_FFX"]} FF; median 131.79 vs 126.84 MHz; 2 of 3 seeds improve. Exact FASM replay. Same 1,563 retired / 5,907 cycles gives 35.88 estimated MIPS; Lean-PC-front: 1,563 / 4,750 cycles, 38.24 MIPS (strict116 pass/117 fail). SplitMem ASIC: 1,563 / 6,313 cycles.',8.2,10.4);foot(3)
#4
head(4,'Why timing improved','Architecture trade-offs | exact native route evidence')
y=105;y=sec(y,'Tested datapath changes and mapping')
y=table(y,['Strategy','Change','Trade-off / result'],[['SplitMem','Register address; validate on next stage','+406 workload cycles; 632 MHz global ASIC'],['DecoupleValid','Payload updates only meaningful with mem_valid','Same cycles; 120.48 MHz FPGA'],['SplitShift','Two stages for barrel shift','Slower, 106.34 MHz max; rejected'],['UnifiedShift','One right shifter; reverse bits for left','Same cycles; 121.97 MHz FPGA'],['No-wide-LUT','Same RTL, Yosys -nowidelut','122.49 MHz best; lower median'],['Precompute','Register shift setup and adder RHS in FETCH','127.86 MHz; all 3 seeds improved'],['PC front','Precompute PC+4/direct target in FETCH','135.61 MHz; 2/3 seeds improve'],['Carry clone','Four 8-bit carry groups; reset fanout','1204 MHz previous extracted peak'],['New architecture',label,f'{asic["peak"]} MHz; CPI {cc/1563:.2f}']],[101,222,200],rh=18,sz=7.6)
y=plot(O/'fpga_paths3.png',y,144);y=para(y,'FPGA path coordinates read from native nextpnr reports. Plot connects reported logic locations (not actual wire geometry or screenshot). Routing dominates the critical path; separating control and payload changes mapping and can reduce its cost.',8.3,11.4)+9
from PIL import Image
for f in ('route','detail'):
 p=GHZ/('openroad_native_'+f+'.png'); im=Image.open(p).convert('RGB');im.thumbnail((720,720));im.save(O/('native_'+f+'.jpg'),quality=86)
for j,(f,title) in enumerate([('route','Full route · 250 × 250 µm'),('detail','Routing detail · 35 × 35 µm')]):
 x=X+35+j*260;c.drawImage(str(O/('native_'+f+'.jpg')),x,H-y-144,width=144,height=144);t(x,y+156,title,7.2,True)
y+=171;y=para(y,'Native OpenROAD +GUI save_image exports of the exact accepted high-frequency ODB (not reconstructed drawings). Full-window capture unavailable; these are genuine layout viewport exports. Both original PNGs and capture Tcl preserved.',8.3,11.1)+7
cy4=json.load(open('RISC_V_Independent_Cycle04_Evidence.json')); trials=cy4['fpga']; y=para(y,f'New pipeline trades frequency for latency: 1,563 retired / {cc:,} cycles gives CPI {cc/1563:.2f} and {asic["peak"]*1563/cc:.2f} estimated MIPS vs 184.96 for the 747 MHz SplitMem (CPI 4.04). Keep both as Pareto options; no physical board or silicon measurement.',8.3,11.1)+7
y=logbox(y,['PC front paired: 121.08 / 131.79 / 135.61 MHz; strict 135 PASS','Lean-PC-front: 116.23 / 113.13 / 111.16 MHz; exact FASM strict116 PASS','New valid-reset FPGA 126.87 MHz; ABC9-DFF 130.92 MHz; neither beats PC-front'])
foot(4)
#5
head(5,'Verification and conclusion','What is proven, what remains, and how to reproduce')
y=105;y=sec(y,'Functional and timing coverage')
y=table(y,['Verification','Executed checks','Result'],[['RTL vectors','Selected variant: 1,563 × 32 = 50,016 register checks','PASS'],['Fetched program','206 retired; 16 Fibonacci results, sum 1596','PASS'],['Negative & stalls','10 illegal/misaligned + stalled memory/reset per RTL','PASS'],['Cycle-level comparison','20,000 samples × 11; controls + valid bus + regs','PASS'],['FPGA mapped regression','Mapped wrapper, 1,563 retires and 32 signature values','PASS'],['Native FPGA audit',f'{46+15+strict_audited+51} routed report audits; 78 pins/clock/endpoint coverage','PASS'],['New extracted mapped test',f'1,563 retired, 32 signature values, {cc:,} cycles','PASS'],['Extended independent seed','Selected variant: 10,063 × 32 = 322,016 register checks','PASS']],[147,324,52],rh=19,sz=7.3)
y=para(y,'SAT proves separated carry/comparison arithmetic and bank-select identities; selected variant passes directed reset tests. The cycle-level miter compares valid payloads, architectural state and control; it is not unbounded whole-core formal equivalence. FPGA timing does not include I/O board constraints or hold signoff.',8.6,11.7)+11
y=sec(y,'Historical assigned core — kept separate')
y=table(y,['Previously reported commercial evidence','Result'],[['ASIC ICC2 V125.1, 330 MHz trial','Setup -0.303 → -0.063 ns; hold -0.025 ns; 144 DRC (reject)'],['FPGA original implementation','70 MHz selected pass; 100 MHz fail; WNS -3.719 ns'],['Open-source independent fixtures','Verified flow only, not assigned core closure']],[210,313],rh=19,sz=7.3)
y=para(y,'Independent design results are not attributed to the assigned RTL; previous reports and raw evidence are preserved.',8.5,11.5)+8
y=sec(y,'Reproduce and inspect')
y=para(y,'Yosys 0.72+34 (f91aacab1), OpenROAD 2.0-17598-ga008522d8, Nangate45/ORFS 4d6cab2e, openXC7 8f0c4902, Icarus. Native archive SHA-256 '+archive_sha[:16]+'; accepted ODB '+asic['sha256']['carry1000.odb'][:16]+'; FPGA exact FASM e300b4a125c7 (135 MHz). Automated extreme_opt.py executes native mapped/RTL checks, 3-seed routes, strict replay and Pareto ranking; source and evidence preserve RTL variants, SDC, native logs and hashes. Exact native timing replay, DRT, SPEF, electrical checks and mapped vector PASS; replay script and original logs preserved. 747/135 prior proof also independently replayed. No altered clocks.',8.3,11.4)+9
y=sec(y,'Power / energy estimate at common 300 MHz')
y=table(y,['Design','Total power','Dynamic / leakage','Est. pJ/instr*'],[['Fast ECO','6.23 mW','5.84 / 0.393 mW','78.5'],['SplitMem 747','6.40 mW','5.99 / 0.406 mW','86.2'],['New pipeline',os.environ.get('GHZ_POWER','see native log'),os.environ.get('GHZ_DYN_LEAK','see native log'),os.environ.get('GHZ_ENERGY','see native log')]],[115,98,170,140],rh=16,sz=7.3)
y=para(y,'*OpenSTA vectorless activity 0.1/duty 0.5, typical corner, same 300 MHz. Energy = modeled total power / vector throughput; not measured runtime energy. FPGA power unavailable.',8,10.2)+9
y=sec(y,'Engineering decision')
y=para(y,f'Choose the selected pipeline for highest checked single-corner extracted ASIC ({asic["peak"]} MHz); +{100*(asic["peak"]/585-1):.1f}% vs Fast ECO; choose PC target precompute no-wide-LUT for highest observed FPGA setup estimate ({fp_peak:.2f} MHz) and Lean-PC-front for the best estimated workload throughput (38.24 MIPS); all three seeds exceed 111 MHz. Use 1 GHz as the demonstrated TT ASIC stretch target; maintain 747 MHz SplitMem for higher workload throughput. 100 MHz FPGA passes. No fabrication signoff or physical FPGA validation.',8.8,12)+10
y=para(y,'Primary technical sources: RISC-V Unprivileged ISA (riscv.org); YosysHQ Yosys documentation; OpenROAD Project documentation; openXC7 project (github.com/openXC7).',7.7,10.4,col=GREY);foot(5)
c.save();print(file, file.stat().st_size, 'headline',asic['peak'],fp_peak,'audited',46+15+strict_audited+51)
