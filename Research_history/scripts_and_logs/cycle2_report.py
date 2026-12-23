from pathlib import Path
import json,csv,re,collections
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PatchCollection
from matplotlib.patches import Rectangle
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
P=Path('fast/eco_retry'); O=Path('cumulative_output'); W,H=A4
for nm,n in [('D','DejaVuSans'),('DB','DejaVuSans-Bold')]:pdfmetrics.registerFont(TTFont(nm,f'/usr/share/fonts/truetype/dejavu/{n}.ttf'))
old=Path('fast/joint'); log=(P/'electrical_eco_retry.log').read_text(); freq=(P/'electrical_eco.freq.log').read_text(); cert=(P/'electrical_eco.final_electrical.log').read_text(); func=(P/'electrical_eco.function.log').read_text(); assert 'Number of violations = 0.' in log and 'ELECTRICAL_VIOLATORS_BEGIN\nELECTRICAL_VIOLATORS_END' in cert and 'retired=1563' in func and (P/'electrical_eco.drc').stat().st_size==0
fre=[tuple(map(float,r)) for r in re.findall(r'FREQUENCY (\d+)\nworst slack ([\d.-]+)\nworst slack ([\d.-]+)\ntns ([\d.-]+)',freq)]; assert len(fre)==9 and max(f for f,s,h,t in fre if min(s,h)>=0 and t==0)==585
plt.style.use('seaborn-v0_8-whitegrid'); fig,ax=plt.subplots(figsize=(7,2.5)); ax.plot([r[0] for r in fre],[r[1]*1000 for r in fre],'o-',label='Setup WNS',color='#007E85');ax.plot([r[0] for r in fre],[r[2]*1000 for r in fre],'s-',label='Hold WNS',color='#316FA3');ax.axhline(0,color='black',lw=.8);ax.axvline(585,color='#C47537',ls='--');ax.set(xlabel='Clock target (MHz)',ylabel='Worst slack (ps)');ax.legend(loc='lower left',fontsize=8);fig.tight_layout();fig.savefig(O/'eco_freq.png',dpi=150);plt.close(fig)
fig,axs=plt.subplots(1,2,figsize=(7,2.75));
for ax,p,title in zip(axs,[Path('fast/routed_layout.csv'),P/'electrical_eco_layout.csv'],['Before: 583 MHz route','After: 585 MHz route']):
 rows=list(csv.DictReader(p.open())); rects=[]; colors=[]
 for r in rows:
  x,y,x2,y2=[int(r[k])/2000 for k in ('xmin','ymin','xmax','ymax')];rects.append(Rectangle((x,y),x2-x,y2-y));colors.append('#BE664F' if 'BUF' in r['master'] else '#3E89A4' if 'DFF' in r['master'] else '#A5C0BB')
 pc=PatchCollection(rects,facecolors=colors,edgecolor='none');ax.add_collection(pc);ax.set_xlim(0,250);ax.set_ylim(0,250);ax.set_aspect('equal');ax.set_title(title,fontsize=9);ax.set_xlabel('x (µm)');ax.set_ylabel('y (µm)')
fig.tight_layout();fig.savefig(O/'eco_native_layout.png',dpi=160);plt.close(fig)
q=[]
for p in [Path('fast/tune5_w10'),*sorted(Path('fast').glob('tune[6789]*'))]:
 a=json.load((p/'audit.json').open());d=json.load((p/'report.json').open());z=collections.defaultdict(float)
 for e in d['critical_paths'][0]['path']:z[e['type']]+=e['delay']
 assert a['timing_complete_internal'];q.append((p.name,a['mhz'],z['routing'],z['logic']+z['clk-to-q']+z['setup']))
fig,ax=plt.subplots(figsize=(7,2.5));names=[x[0].replace('tune','Seed ').replace('_w',', w=') for x in q];ax.barh(names,[x[2] for x in q],color='#267D91',label='Routing');ax.barh(names,[x[3] for x in q],left=[x[2] for x in q],color='#E2AA60',label='Logic + clock-to-Q + setup');ax.set_xlabel('Worst internal path duration (ns)');ax.invert_yaxis();ax.legend(fontsize=8);fig.tight_layout();fig.savefig(O/'fpga_path.png',dpi=150);plt.close(fig)
c=canvas.Canvas(str(O/'cycle2.pdf'),pagesize=A4)
def t(x,y,s,size=9,b=False,col='#15384D'):
 c.setFont('DB' if b else 'D',size);c.setFillColor(HexColor(col));c.drawString(x,H-y,str(s))
def para(y,s,size=9,lead=12):
 for line in simpleSplit(s,'D',size,W-76):t(38,y,line,size);y+=lead
 return y
def title(s,sub):
 t(38,35,'INDEPENDENT RTL | OPTIMIZATION CYCLE 02 | NATIVE TOOL RESULTS',8,True,'#45808B');t(38,66,s,22,True);t(38,84,sub,9);c.setStrokeColor(HexColor('#13888A'));c.line(38,H-94,W-38,H-94)
def box(y,ls):
 c.setFillColor(HexColor('#173246'));c.roundRect(38,H-y-13*len(ls)-12,W-76,13*len(ls)+12,6,fill=1,stroke=0);c.setFillColor(HexColor('#F0F6F6'));c.setFont('Courier',8.5)
 for j,l in enumerate(ls):c.drawString(46,H-y-15-13*j,l)
 return y+13*len(ls)+22
def table(y,heads,rows,widths):
 for j,row in enumerate([heads]+rows):
  c.setFillColor(HexColor('#14374D' if j==0 else '#EAF3F5' if j%2 else '#FFFFFF'));c.rect(38,H-y-20,W-76,20,fill=1,stroke=0);x=42
  for val,w in zip(row,widths):t(x,y+14,val,8.3,j==0,'#FFFFFF' if j==0 else '#15384D');x+=w
  y+=20
 return y+12

title('ASIC: electrical ECO closed','Native OpenROAD 2.0-17598 | Nangate45 TT | post-detailed route with OpenRCX SPEF')
y=116;y=para(y,'Objective: remove the remaining max-capacitance violation without degrading setup/hold or losing routing closure. Repair_design inserted one buffer on a copy of the verified route; detailed placement and incremental routing then ran to completion with the previous constraints preserved.')+11
y=table(y,['Metric','Previous Fast','ECO candidate','Decision'],[['Peak fixed-route test','583 MHz','585 MHz','+2 MHz'],['Setup / hold at peak','+0.102 / +19.078 ps','+1.440 / +18.247 ps','PASS'],['Setup / hold at 300 MHz','+1.618169 / +0.019078 ns','+1.625371 / +0.018247 ns','PASS'],['Final internal DRT','0','0','PASS'],['Max cap violations','1','0','PASS'],['Max slew / pulse-width violations','0 / 0','0 / 0','PASS'],['Cell area','17,827 µm²','17,834 µm²','+0.039%']],[159,140,143,75]);
y=box(y,['Actual DRT progression: 700 -> 123 -> 80 -> 0','585 MHz: setup 0.001440 ns; hold 0.018247 ns; TNS 0','586 MHz: setup -0.001477 ns; hold 0.018247 ns; FAIL','Electrical violators: none (max slew, max cap, pulse width)','Icarus: PASS, 1563 retired, 32 signature values, 5907 cycles'])
c.drawImage(str(O/'eco_freq.png'),41,H-y-172,width=513,height=172,mask='auto');y+=186
y=para(y,'Audit: 1,623 unannotated drivers independently confirmed unloaded; zero partially annotated drivers. Two unconstrained output bits are the physically tied-zero aligned address bits (LOGIC0_X1/Z). Single-corner educational EDA result, not foundry signoff or fabricated-chip validation.',8.6,11.5)
c.showPage();title('Physical evidence and FPGA tuning','Real extracted placement coordinates and native nextpnr critical-path data')
c.drawImage(str(O/'eco_native_layout.png'),42,H-305,width=511,height=198,mask='auto');y=316;y=para(y,'Figure: both images reconstructed directly from the before/after native OpenDB cell bounding boxes; not GUI screenshots. Blue = DFF, red = buffer, grey-green = other cells.',8.6,11.5)+12
y=table(y,['Seed / timing weight','Fmax (MHz)','Routing (ns)','Other (ns)','Audit'],[[names[i],f'{x[1]:.3f}',f'{x[2]:.3f}',f'{x[3]:.3f}','PASS'] for i,x in enumerate(q)],[170,95,100,85,65]);c.drawImage(str(O/'fpga_path.png'),42,H-y-175,width=511,height=175,mask='auto');y+=186
y=para(y,'Four additional native FPGA routes completed on the same mapped Fast RTL, part, clock and fixed pins. All four meet 100 MHz and pass internal timing coverage; none beats the prior 118.55 MHz best. Total audited routed reports: 46. The path breakdown suggests routing delay dominates these trials, so a further architectural or placement-locality improvement is more promising than indiscriminate seed sweeps.',9,12)+8
y=para(y,'Reproducibility: all source, placement, SPEF, DRC and native logs retained. Exact 585 MHz path report is generated with extracted parasitics and the common I/O and uncertainty constraints. FPGA hold and board I/O measurements remain unverified.',8.8,12)
c.showPage();c.save()
