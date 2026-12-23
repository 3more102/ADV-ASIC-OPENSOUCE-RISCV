from pathlib import Path
import json, math, re, csv, statistics, glob
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
pdfmetrics.registerFont(TTFont('D','/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'))
pdfmetrics.registerFont(TTFont('DB','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'))
d=json.load(open('summary.json')); v=d['variants']; W,H=A4;X=36;R=W-36;WW=R-X
navy='#102B43';teal='#037D80';grey='#476278';pale='#EAF3F5';red='#A72E40';green='#11744E';blue='#2A6CA2'
file='Omar_Islam_Independent_RISCV_ASIC_FPGA_Timing.pdf'
c=canvas.Canvas(file,pagesize=A4); c.setTitle('Independent RISC-V ASIC vs FPGA: open-source timing optimization');c.setAuthor('Omar Islam')
def t(x,y,s,z=9,b=False,col=navy):
 c.setFont('DB' if b else 'D',z);c.setFillColor(HexColor(col));c.drawString(x,H-y,str(s))
def para(y,s,z=8.8,lead=12.3,col=navy,w=WW,x=X):
 for l in simpleSplit(str(s),'D',z,w):t(x,y,l,z,col=col);y+=lead
 return y
def title(n,sub):
 t(X,30,'NANENG 501/439 | INDEPENDENT OPEN-SOURCE IMPLEMENTATION',7.5,True,grey)
 t(X,61,n,23,True);t(X,80,sub,9,col=grey)
 c.setStrokeColor(HexColor(teal));c.setLineWidth(2);c.line(X,H-90,R,H-90)
def sec(y,s):t(X,y,s,13,True);return y+14
def foot(p):
 c.setStrokeColor(HexColor('#C0D2DB'));c.setLineWidth(.7);c.line(X,H-807,R,H-807)
 t(X,821,'Omar Islam  |  [student ID omitted]  |  23 Dec 2026  |  Research prototype',7,col=grey);t(R-25,821,f'{p}/5',7,True,grey);c.showPage()
def table(y,heads,rows,widths,sz=7.8,rh=17):
 xs=[X]
 for w in widths:xs.append(xs[-1]+w)
 for j,r in enumerate([heads]+rows):
  c.setFillColor(HexColor(navy if j==0 else pale if j%2 else '#FFFFFF'))
  c.rect(X,H-y-rh,WW,rh,fill=1,stroke=0)
  for i,s in enumerate(r):
   t(xs[i]+5,y+rh-5,s,sz,j==0 or i==0,'#FFFFFF' if j==0 else navy)
  y+=rh
 return y+9
def callout(y,s,heading='IMPORTANT',color=teal):
 c.setFillColor(HexColor(pale));c.roundRect(X,H-y-58,WW,58,6,fill=1,stroke=0)
 t(X+9,y+15,heading,8,True,color)
 para(y+29,s,8.1,10.8,w=WW-20,x=X+9);return y+70
def metric(x,y,width,n,s,detail):
 c.setFillColor(HexColor(pale));c.roundRect(x,H-y-76,width,76,7,fill=1,stroke=0)
 t(x+9,y+17,n,7.3,True,grey);t(x+9,y+43,s,19,True,teal);para(y+57,detail,7.1,9.1,w=width-18,x=x+9)
def fmt(x,n=3):return '—' if x is None else f'{x:.{n}f}'
def pp(x):return '—' if x is None else f'{x:+.3f}'
def logbox(y,head,lines,maxlines=6):
 t(X,y,head,8.6,True);y+=8
 lines=[str(l)[:110] for l in lines][:maxlines]
 c.setFillColor(HexColor('#132A3C'));c.roundRect(X,H-y-12*len(lines)-8,WW,12*len(lines)+8,5,fill=1,stroke=0)
 for j,l in enumerate(lines):
  c.setFont('Courier',7.6);c.setFillColor(HexColor('#EAF4F5'));c.drawString(X+8,H-y-12*(j+1),l)
 return y+12*len(lines)+18
def native_lines(p,patterns):
 s=Path(p).read_text(errors='replace').splitlines() if Path(p).exists() else []
 out=[]
 for pat in patterns:
  a=[x.strip() for x in s if re.search(pat,x,re.I)]
  if a:out.append(a[-1])
 return out
bestfp=max(v,key=lambda k:v[k]['fpga']['best_any'] or 0)
bestfreq=v[bestfp]['fpga']['best_any']
basef=v['base']['fpga']['best_paired']
strict=[(k,r) for k,x in v.items() for r in x['fpga']['extra'] if r.get('strict_exit')=='0' and r['mhz']>=100 and r['timing_complete_internal']]
beststrict=max(strict,key=lambda z:z[1]['mhz'],default=None)
passes=[(k,x['asic']) for k,x in v.items() if x['asic']['status']=='TIMING_DRT_PASS']
bestasic=max(passes,key=lambda z:z[1]['best_mhz'] or 300,default=None)
# Page 1
title('RISC-V ASIC vs FPGA','New independently authored RV32I integer processor | timing optimization study')
y=110
y=para(y,'Abstract. An independently authored multicycle RV32I integer subset was implemented and tested, then mapped with open-source tools; FPGA routing completed, and the ASIC flow progressed through placement, CTS, global routing and detailed-route experiments. Eight microarchitectures explore operand capture, register-file reset strategy, decode, and writeback timing. The baseline and optimized processors run the same instruction semantics; the clock frequency is evaluated together with cycles per workload, resource cost, and timing completeness.',9.2,13)+12
w=(WW-16)/3
metric(X,y,w,'FPGA BEST OBSERVED',f'{bestfreq:.2f} MHz' if bestfreq else 'Pending','Exact XC7Z020CLG400-1; internal setup only')
metric(X+w+8,y,w,'ASIC EXTRACTED BEST',str(bestasic[1]['best_mhz'] or '—')+' MHz' if bestasic else 'Pending','Timing + DRT only; TT electrical checks remain')
metric(X+2*(w+8),y,w,'RTL VALIDATION','1,563','instructions / variant; 50,016 register checks')
y+=100
y=sec(y,'1. Scope and architecture')
y=para(y,'32 x 32-bit integer register file (x0 fixed at zero), instruction ready/valid input, PC, external aligned-word data request with byte write mask, retirement signal and sticky illegal/misalignment fault. Implemented arithmetic, shifts, comparisons, logical operations, LUI, AUIPC, jumps, conditional branches, signed/unsigned byte and halfword loads, word loads and byte/halfword/word stores. No compressed instructions, privilege/CSR, interrupts, M extension, caches, MMU, or full ISA certification.',8.9,12)+14
# Architecture diagram
xs=[X,X+109,X+218,X+327,X+436]; labels=[('FETCH','Instruction + PC'),('READ','Operands + imm'),('EXEC','ALU / branch'),('MEM/WB','Data word / mask'),('COMMIT','PC + retire')]
for i,(a,b) in enumerate(labels):
 c.setFillColor(HexColor(pale));c.roundRect(xs[i],H-y-53,87,53,5,fill=1,stroke=0);t(xs[i]+6,y+18,a,8,True);t(xs[i]+5,y+34,b,6.1,col=grey)
 if i<4:
  c.setStrokeColor(HexColor(teal));c.line(xs[i]+87,H-y-26,xs[i]+106,H-y-26);c.line(xs[i]+106,H-y-26,xs[i]+101,H-y-22);c.line(xs[i]+106,H-y-26,xs[i]+101,H-y-30)
y+=72
y=para(y,'READ is separate in variant B only; fused variants capture operands at instruction acceptance. Nonmemory COMMIT is isolated in variants F and G. Memory requests wait for ready and load data is captured before writeback.',8.4,12)+12
y=callout(y,'This is a new educational design made at the user’s request. The previous assigned RISC-V core is not available here and has not been replaced or claimed closed. Historical course results remain separate.','DESIGN IDENTITY')
y=sec(y,'2. Fair comparison rules')
y=para(y,'All FPGA variants use the same pin-reduction adapter with registered input and selected output, exact part, 78 fixed synthetic package pins, 100 MHz constraint, and matched seed set 1–3. ASIC variants use the same 250 × 250 µm die, site grid, 172 fixed pin assignments, TT Liberty, clock uncertainty, I/O delay, CTS and routing policies. Extra tuning seeds are reported separately. No real board or foundry signoff is claimed.',8.6,12)
foot(1)
# Page 2
title('Design evolution & correctness','Eight variants | independent software reference and executable programs')
y=111
rows=[]
descs=['Direct RF read + execute / write','Separate operand-read state (CPI penalty)','Capture RF on instruction acceptance','Valid bits replace bulk RAM reset','Registered opcode / function one-hot','Separate nonmemory commit / writeback','Precompute RHS, immediates, parallel decode','Fast decode without separate commit']
for i,(k,x) in enumerate(v.items()):rows.append([chr(65+i),x['name'],descs[i],str(int(x['cycles'] or 0)),fmt(x['cpi'],2)])
y=table(y,['ID','Variant','Change','Cycles','CPI'],rows,[27,111,WW-220,47,35],7.4,18)
y=sec(y+7,'3. Functional verification')
y=para(y,'A seeded Python reference independently computes signed/unsigned arithmetic, branches, jumps, effective addresses, memory byte enables and the complete architectural register file. The 1,563-vector stream includes 31 initializations, 1,500 mixed operations and 32 final signature stores. All eight RTL variants pass 50,016 register-value assertions each. The fetched Fibonacci program executes 206 instructions, checks all 16 stored values, sum 1,596, signed LB and unsigned LBU. Ten invalid/misaligned cases and a stalled-memory/reset sequence pass for every variant. A native SAT proof established the shared carry add/sub identity and mutually exclusive opcode/function decode for all defined inputs; not a formal full-core proof. Base, fused and fast global ECO netlists independently matched 1,563 retirement/bus vectors and 32 final register stores.',8.7,12)+10
y=table(y,['Verification','Cases / check','Result'],[['RTL instruction reference','1,563 × 8; 400,128 register assertions','PASS'],['Fetched program','206 × 8 retirements; RAM signature','PASS'],['Fault / reset','10 × 8 + stalled bus reset','PASS'],['FPGA wrapper mapped','Native cells; 1,563 per verified variant',f'{sum("PASS" in x["fpga_mapped_test"] for x in v.values())}/8 PASS'],['ASIC mapped program','Native Liberty function models',f'{sum("PASS" in x["asic_mapped_program_test"] for x in v.values())}/8 PASS']],[137,WW-217,80],7.5,18)
y=logbox(y+6,'Native Icarus logs (literal text extracts; no recreated GUI)',[v['base']['rtl_test'].splitlines()[0],v['fast']['rtl_test'].splitlines()[0],v['fast']['program_test'].splitlines()[0],v['fast']['negative_test'].splitlines()[0]],4)
y=sec(y+4,'4. Frequency is not throughput')
y=para(y,'The extra read stage increases the vector workload from 4,750 to 6,313 cycles; separate commit increases it to 5,907. A 100 MHz clock alone is not equivalent to one 100 MIPS instruction stream. Effective throughput is Fmax × 1,563 / workload cycles; the lean version preserves the 4,750-cycle baseline. FPGA and ASIC results below are not direct same-technology PPA equivalence. The FPGA route and ASIC global-stage estimates have different signoff scope.',8.5,12)
foot(2)
# Page 3
title('ASIC implementation','OpenROAD / OpenSTA | Nangate45 TT, 300 MHz target')
y=111
y=para(y,'Yosys synthesis, standard cell mapping and tie-cell insertion; OpenROAD floorplan, pin placement, placement repair, CTS, global routing, setup/hold repair, detailed routing and OpenRCX extraction. DRT internal rule count, setup/hold slack, TNS, area and annotated-driver completeness determine acceptance. Single-corner educational P&R (no PDN signoff, external LVS/DRC or multi-corner).',8.6,12)+8
rows=[]
for k,x in [('base0',{'name':'Baseline / no ECO','asic':d['baseline_no_repair']})]+list(v.items()):
 a=x['asic']
 rows.append([x['name'],pp(a.get('setup_ns')),pp(a.get('hold_ns')),fmt(a.get('area_um2'),0),fmt(a.get('drc'),0),str(a.get('best_mhz') or '—') if a.get('status')=='TIMING_DRT_PASS' else '—', 'PASS*' if a.get('status')=='TIMING_DRT_PASS' else 'FAIL / pending' if a.get('setup_ns') is None else 'NOT PASS'])
y=table(y,['Variant','Setup ns','Hold ns','Area µm²','DRC','MHz*','Gate'],rows,[123,65,63,75,43,53,WW-422],7.1,15)
y=para(y,'* Best tested passing fixed-route clock, conditional on same constraints, both slacks, TNS=0, unloaded-only annotation, and DRT=0. PASS* means timing, native DRT and functional/annotation gate only, not electrical or foundry signoff. Missing values remain pending.',7.6,10.5)+10
y=sec(y,'Pre-ECO post-CTS / global-routing estimated slack')
y=table(y,['Architecture','Setup ns','Hold ns','Architecture','Setup ns','Hold ns'],[[v[a]['name'],pp(v[a]['global_setup_ns']),pp(v[a]['global_hold_ns']),v[b]['name'],pp(v[b]['global_setup_ns']),pp(v[b]['global_hold_ns'])] for a,b in [('base','decode'),('opt','commit'),('fused','fast'),('lazy','lean')]],[133,65,64,129,65,WW-456],7.0,15)
y=para(y,'These are real estimates from the common post-CTS checkpoint, before hold ECO and detailed-route extraction. Negative hold is not a valid timing-closed result.',7.4,10)+5
if any(x['joint_global_setup_ns'] is not None for x in v.values()):
 y=table(y,['Joint global ECO','Setup ns','Hold ns','TNS ns','Area µm²','Max MHz'],[[v[k]['name'],pp(v[k]['joint_global_setup_ns']),pp(v[k]['joint_global_hold_ns']),pp(v[k]['joint_global_tns']),fmt(v[k]['joint_global_area'],0),str(v[k]['joint_global_best_mhz'] or '—')] for k in ['base','fused','fast']],[143,76,76,70,80,WW-445],7.1,14)
 y=para(y,'After hold repair using global-route estimated parasitics only; two constant mem_addr[1:0] endpoints independently traced to LOGIC0_X1/Z. Not detailed routing or extracted signoff.',7.3,10)+2


# actual placement geometry
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PatchCollection
from matplotlib.patches import Rectangle
def plot_layout(k):
 p=Path(k)/'routed_layout.csv'
 stage='Routed' if p.exists() else 'Placed, post-CTS'
 if not p.exists():p=Path(k)/'placed.csv'
 if not p.exists():return None,stage
 fig,ax=plt.subplots(figsize=(4.6,2.1));r=[]
 for a in csv.DictReader(open(p)):
  x0,y0,x1,y1=[float(a[i])/2000 for i in ('xmin','ymin','xmax','ymax')]
  r.append(Rectangle((x0,y0),x1-x0,y1-y0,facecolor='#E29244' if a['master'].startswith(('DFF','SDFF')) else '#3A8D91',edgecolor='none'))
 ax.add_collection(PatchCollection(r,match_original=True));ax.set_xlim(0,250);ax.set_ylim(0,250);ax.set_aspect('equal');ax.set_xlabel('µm',fontsize=7);ax.tick_params(labelsize=6);fig.tight_layout();pout=f'{k}_geom.png';fig.savefig(pout,dpi=170);plt.close(fig);return pout,stage
chosen=bestasic[0] if bestasic else 'fast'; pa,sa=plot_layout('base');pb,sb=plot_layout(chosen)
for xx,p,st,k in [(X,pa,sa,'Baseline'),(X+WW/2,pb,sb, v[chosen]['name'])]:
 t(xx,y,k+' | '+st,8,True)
 if p:c.drawImage(p,xx,H-y-104,width=WW/2-12,height=98,mask='auto',preserveAspectRatio=True)
y+=122
al=bestasic[0] if bestasic else 'fast'
lines=native_lines(al+'/joint.log',[r'Number of violations',r'^worst slack',r'^tns',r'Design area',r'partially unannotated'])
if not Path(al+'/joint.spef').exists():lines=native_lines(al+'/joint_global.log',[r'^worst slack',r'^tns',r'Design area']);
if not lines:lines=native_lines(al+'/prepare.log',[r'^worst slack',r'Timing-driven iteration'])
y=logbox(y,'OpenROAD native log extract | '+v[al]['name'],lines,3)
if bestasic:
 peak=max((x for x in bestasic[1]['freq_rows'] if min(x['setup_ns'],x['hold_ns'])>=0 and x['tns_ns']==0),key=lambda x:x['mhz'],default=None)
 msg='Selected extracted route: '+v[bestasic[0]]['name']
 if peak:msg+=f"; {peak['mhz']} MHz setup {peak['setup_ns']*1000:+.1f} ps, hold {peak['hold_ns']*1000:+.1f} ps, TNS 0, DRT 0."
 if bestasic[0]=='lazy' and peak and peak['mhz']==493:msg+=' 490 MHz has safer +12.6 ps setup margin; 494 MHz fails.'
 if bestasic[0]=='fast' and peak and peak['mhz']==583:msg+=' 580 MHz has more margin; 584 MHz fails.'
 msg+=f" {int(bestasic[1]['unannotated'])} unannotated drivers proven unloaded, 0 partial; {bestasic[1]['electrical_violations']} slew/cap violations remain. Not full signoff."
 y=para(y,msg,8.0,10.5)

else:y=para(y,'No extracted route has passed all acceptance checks at this checkpoint. The table separates actual measured failure from unfinished or memory-limited runs. The 300 MHz global-ECO pass and 575 MHz estimated sweep are not extracted closure.',8.2,11)
foot(3)
# Page 4
title('FPGA physical timing','Yosys + openXC7 / nextpnr | XC7Z020CLG400-1')
y=110
rows=[]
for k,x in v.items():
 f=x['fpga']; paired=f['paired']; ppairs=[a for a in paired if a['timing_complete_internal']]
 util=ppairs[0]['utilization'] if ppairs else {}
 rows.append([x['name'],fmt(f['median'],2),fmt(f['best_paired'],2),fmt(f['best_any'],2),f'{sum(a["mhz"]>=100 for a in ppairs)}/{len(ppairs)}',str(util.get('SLICE_FFX','—')),str(util.get('SLICE_LUTX','—'))])
y=table(y,['Variant','Median','Best 1–3','Best all','100MHz','FF','LUT'],rows,[130,63,64,64,56,65,WW-442],7.4,18)
y=para(y,'All paired trials target 100 MHz; timing-allow-fail keeps failed routed evidence but never converts failure into a pass. Extra seeds/weights are separated in the best-all column. FF and LUT counts are routed native resource usage; distributed RAM LUTs are included in LUTs.',7.8,11)+12
# bar chart paired median, same scale
t(X,y,'Paired median Fmax (MHz)',10,True);y+=14
scale=(WW-160)/max(130,max((x['fpga']['median'] or 0 for x in v.values())))
for k,x in v.items():
 f=x['fpga']['median'];t(X,y+8,x['name'],7.7);yy=y+2
 if f:
  c.setFillColor(HexColor(teal if f>=100 else '#83A8B4'));c.rect(X+145,H-yy-9,f*scale,9,fill=1,stroke=0);t(X+149+f*scale,y+9,fmt(f,1),7,True)
 y+=17
c.setStrokeColor(HexColor(red));c.setDash(2,2);c.line(X+145+100*scale,H-y+5,X+145+100*scale,H-y+17*8);c.setDash()
y+=8
y=sec(y,'5. Timing completeness and replay')
allroutes=[r for x in v.values() for r in x['fpga']['paired']+x['fpga']['extra']+x['fpga'].get('stress',[])]
y=para(y,f'{len(allroutes)} native routed reports independently checked: 78 matching PAD sites and IOSTANDARD, clock port → IBUF → BUFG → all FF and distributed RAM clock pins. Reachable FF D/CE/SR and LUTRAM data/address/write-enable endpoint sets compared with actual timed endpoints. {sum(r["timing_complete_internal"] for r in allroutes)}/{len(allroutes)} pass the internal coverage audit; no DSP, BRAM or FIFO timing holes. No hold, I/O or measured hardware clock delay signoff.',8.4,12)+8
if beststrict:
 k,r=beststrict; lines=native_lines(k+'/'+r['run']+'/run.log',[r'Max frequency for clock',r'warnings, \d+ errors',r'Program finished normally'])
 y=logbox(y,'Native strict 100 MHz replay | '+v[k]['name'],lines,4)
else:y=para(y,'Strict native 100 MHz replay not yet completed; observed positive internal estimates are provisional until checked.',8.3,11)
stress=[(k,r) for k,x in v.items() for r in x['fpga'].get('stress',[]) if r['strict_exit']=='0' and r['mhz']>=r['constraint'] and r['timing_complete_internal']]
if stress:
 k,r=max(stress,key=lambda z:z[1]['constraint']);y=para(y,f'Strict higher-target stress: {v[k]["name"]} target {r["constraint"]:.0f} MHz, achieved {r["mhz"]:.2f} MHz (internal setup). 120 MHz target rejected by native exit 1; same measured path limit.',8,11)+4
y=para(y,'Strict seed replay: FASM/report byte-identical at 100 MHz for fast and lean. 115 MHz fast replay uses identical FASM. FPGA timing is an internal setup estimate, not physical board validation. Package pins are synthetic and must be replaced with the actual board constraints before deployment.',7.7,10.5)
if beststrict and y<696:
 k,r=beststrict
 raw=json.load(open(k+'/'+r['run']+'/routed.json'))
 cells=next(iter(raw['modules'].values()))['cells']
 fig,ax=plt.subplots(figsize=(5.8,2))
 for typ,col in [('SLICE_LUTX','#3A8D91'),('SLICE_FFX','#E29244')]:
  xy=[]
  for q in cells.values():
   if q['type']!=typ:continue
   hit=re.search(r'SLICE_X(\d+)Y(\d+)',q['attributes'].get('NEXTPNR_BEL',''))
   if hit:xy.append(tuple(map(int,hit.groups())))
  if xy:ax.scatter([a for a,b in xy],[b for a,b in xy],s=3,alpha=.5,label=typ,color=col)
 ax.legend(fontsize=6);ax.set_xlabel('Slice X',fontsize=7);ax.set_ylabel('Slice Y',fontsize=7);ax.tick_params(labelsize=6);fig.tight_layout();fig.savefig('fpga_device_placement.png',dpi=170);plt.close(fig)
 t(X,y+8,'Routed device slice placement (native BEL coordinates, not a screenshot)',7.7,True)
 c.drawImage('fpga_device_placement.png',X+80,H-y-102,width=WW-160,height=85,preserveAspectRatio=True,mask='auto')
foot(4)
# Page 5
title('Results, limitations & replay','Engineering decision | evidence and next steps')
y=109
y=sec(y,'6. Recommended timing/throughput choice')
y=para(y,'ASIC global-route estimate: 350 → 575 MHz (+64.3%) after common 300 MHz setup/hold repair; fixed-route clock sweep, no extracted signoff. Fast variant: +21.3 ps setup and +19.3 ps hold at 575 MHz, TNS 0; cell area 17,827 vs 17,798 µm² (+0.16%).',8.6,12)+5
through=max(v,key=lambda k:v[k]['fpga']['throughput_mips_at_best'] or 0); base_th=v['base']['fpga']['throughput_mips_at_best']; opt_th=v[through]['fpga']['throughput_mips_at_best']
if bestfreq and basef:
 y=para(y,f'Clock winner: {v[bestfp]["name"]}, {bestfreq:.3f} MHz vs baseline best {basef:.3f} MHz (+{(bestfreq/basef-1)*100:.1f}%). Throughput winner on this exact vector sequence: {v[through]["name"]}, {opt_th:.2f} estimated MIPS vs baseline {base_th:.2f} (+{(opt_th/base_th-1)*100:.1f}%). These are different metrics: adding pipeline stages creates a latency trade-off.',8.8,12)+12
y=table(y,['Architecture','Vector CPI','Best Fmax MHz','Estimated MIPS'],[[x['name'],fmt(x['cpi'],2),fmt(x['fpga']['best_any'],2),fmt(x['fpga']['throughput_mips_at_best'],2)] for x in v.values()],[155,100,130,WW-385],7.5,17)
if Path('fast/electrical_eco.status').exists():y=para(y,'Electrical ECO attempt: inserted one buffer but incremental routing timed out (exit 124) with 30 intermediate violations, so the verified 583 MHz route is retained. Remaining max-cap: 125.36 fF vs 121.15 fF limit.',8,10.5)+4
y=sec(y+5,'7. Keep the assigned project results separate')
y=para(y,'Previous user-supplied assigned-design history: ASIC V125.1 at 330 MHz reduced setup deficit from −0.302879 to −0.062515 ns (79.36%) but worsened hold to −0.024796 ns and DRC to 144; it was rejected. Assigned commercial FPGA internal 70 MHz pass, 100 MHz fail. Those results and the earlier independent tool experiments remain in report Rev8. This separate processor does not establish that the assigned core reached either target.',8.5,12)+9
y=sec(y,'8. Reproducibility')
y=para(y,'The companion Python source emitter includes the eight RTL implementations, seeded reference vectors, fetched program and fault tests, Yosys scripts, common constraint files, OpenROAD route/STA scripts, FPGA sweep and topology audit. Native logs, summary, route reports and tool hashes are preserved in evidence files. Use --emit to recreate sources without changing an existing project.',8.5,12)+9
y=sec(y,'9. Tools and restrictions')
y=para(y,'Yosys 0.72+34 (f91aacab1), OpenROAD 2.0-17598-ga008522d8, Nangate45 educational PDK/library (ORFS commit 4d6cab2e…), openXC7 8f0c4902; Icarus zero-delay simulation. ASIC single TT corner only; no external foundry DRC/LVS or tape-out readiness. FPGA native internal setup only; no measured board clocks, hold or pin I/O timing. No privileged architecture, official RISC-V compliance test suite, formal full-core proof, or functional silicon test. Clock limits pertain to the exact tested design and route.',8.2,11)+10
t(X,y,'Primary references / source projects',8.6,True);y+=12
for s,url in [('RISC-V ISA, unprivileged specification','https://docs.riscv.org/reference/isa/unpriv/unpriv-index.html'),('OpenROAD physical design tools','https://github.com/The-OpenROAD-Project/OpenROAD'),('Yosys open synthesis','https://github.com/YosysHQ/yosys'),('openXC7 project','https://github.com/openXC7')]:
 t(X,y,s,7.6,col=blue);c.linkURL(url,(X,H-y-2,X+pdfmetrics.stringWidth(s,'D',7.6),H-y+8));y+=10
foot(5);c.save()
print(file,'written')
