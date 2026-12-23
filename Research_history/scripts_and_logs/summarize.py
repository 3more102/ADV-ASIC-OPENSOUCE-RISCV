import json,glob,re,pathlib,statistics,hashlib
from audit_fpga import audit
P=pathlib.Path
V=['base','opt','fused','lazy','decode','commit','fast','lean']
names=['Baseline','Read stage','Fused read','Lazy reset RF','Predecode','Commit stage','Fast predecode+WB','Lean predecode']
def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for chunk in iter(lambda:f.read(1<<20),b''):h.update(chunk)
 return h.hexdigest()
def txt(p):return P(p).read_text(errors='replace') if P(p).is_file() else ''
def getnum(pat,s):
 m=list(re.finditer(pat,s,re.M|re.I));return float(m[-1].group(1)) if m else None
def asic(v,mode):
 p=P(v); l=txt(p/(mode+'.log'))
 if not P(p/(mode+'.spef')).is_file():return {'status':'PENDING_OR_FAILED','last_intermediate_drc':getnum(r'Number of violations\s*=\s*(\d+)',l),'error':list(re.findall(r'^.*(?:\[ERROR|^Error:).*$',l,re.M))[-2:]}
 sl=re.findall(r'^worst slack\s+([-\d.]+)',l,re.M)
 drc=getnum(r'Number of violations\s*=\s*(\d+)',l)
 if drc is None:drc=getnum(r'Number of violations\s*:\s*(\d+)',l)
 # OpenROAD final detailed routing log format
 if drc is None:drc=getnum(r'Number of violations\s+(\d+)',l)
 tns=getnum(r'^tns\s+([-\d.]+)',l)
 u=getnum(r'Found\s+(\d+) unannotated drivers',l)
 partial=getnum(r'Found\s+(\d+) partially unannotated drivers',l)
 area=getnum(r'Design area\s+([\d.]+)',l)
 ff=getnum(r'Found (\d+) endpoints with hold violations',l)
 hf=getnum(r'Inserted (\d+) hold buffers',l)
 checks={'setup_ns':float(sl[-2]) if len(sl)>=2 else None,'hold_ns':float(sl[-1]) if len(sl)>=2 else None,'drc':drc,'tns_ns':tns,'area_um2':area,'unannotated':u,'partial':partial,'hold_initial_endpoints':ff,'hold_buffers':hf}
 audit_log=txt(p/(mode+'.audit.log'))
 unloaded=set(txt(p/(mode+'.unloaded.txt')).splitlines())
 unann=[]
 if audit_log:
  for x in re.findall(r'Found \d+ unannotated drivers\.\s*\n(.*?)Found \d+ partially unannotated drivers',audit_log,re.S):
   unann.extend(y.strip() for y in x.splitlines() if y.strip())
 checks['unloaded_proven']=bool(audit_log and u is not None and (u==0 or (len(unann)==u and set(unann)<=unloaded)))
 checks['electrical_violations']=len(re.findall(r'\(VIOLATED\)',l[l.find('\nmax slew\n'):] if '\nmax slew\n' in l else l[l.find('\nmax capacitance\n'):] if '\nmax capacitance\n' in l else ''))
 checks['routed_function_pass']='PASS' in txt(p/(mode+'.function.log'))
 freq=txt(p/(mode+'.freq.log'))+'\n'+txt(p/(mode+'.refine.log')); rows=[]
 for f,s,h,t in re.findall(r'FREQUENCY (\d+)\s+worst slack ([-\d.]+)\s+worst slack ([-\d.]+)\s+tns ([-\d.]+)',freq):
  rows.append(dict(mhz=int(f),setup_ns=float(s),hold_ns=float(h),tns_ns=float(t)))
 rows=list({r['mhz']:r for r in rows}.values()); rows.sort(key=lambda r:r['mhz']); checks['freq_rows']=rows
 checks['best_mhz']=max([r['mhz'] for r in rows if min(r['setup_ns'],r['hold_ns'])>=0 and r['tns_ns']==0],default=None)
 if all(checks[k] is not None for k in ('drc','setup_ns','hold_ns','tns_ns')):
  checks['status']='TIMING_DRT_PASS' if drc==0 and min(checks['setup_ns'],checks['hold_ns'])>=0 and tns==0 and partial==0 and checks['unloaded_proven'] and checks['routed_function_pass'] else 'FAIL_OR_COVERAGE_PENDING'
 else:checks['status']='INCOMPLETE'
 return checks
data={'variants':{},'labels':names,'scope':'New independent RV32I subset; unrelated to assigned core RTL'}
for v,n in zip(V,names):
 p=P(v); log=txt(p/'test.log') or txt(p/'lazy_tb.log'); cycles=getnum(r'total_cycles=(\d+)',log)
 rows=[];tunes=[];stress=[]
 for folder in sorted(p.glob('*')):
  if not folder.is_dir() or not (folder/'routed.json').exists() or not (folder/'report.json').exists():continue
  if not folder.name.startswith(('sweep','tune','strict')):continue
  try:
   a=audit(folder);a['run']=folder.name; a['strict_exit']=txt(folder/'native_status').strip() or None
   (rows if folder.name.startswith('sweep') else stress if a['constraint']!=100 else tunes).append(a)
  except Exception as exc:print('AUDIT_REFUSED',v,folder.name,exc)
 mhzs=[r['mhz'] for r in rows if r['timing_complete_internal']]
 best=max([r['mhz'] for r in rows+tunes if r['timing_complete_internal']],default=None)
 gsl=re.findall(r'^worst slack\s+([-\d.]+)',txt(p/'prepare.log'),re.M)
 jsl=re.findall(r'^worst slack\s+([-\d.]+)',txt(p/'joint_global.log'),re.M)
 jtns=getnum(r'^tns\s+([-\d.]+)',txt(p/'joint_global.log'))
 jfr=[]
 for f,ss,hh,tt in re.findall(r'FREQUENCY (\d+)\s+worst slack ([-\d.]+)\s+worst slack ([-\d.]+)\s+tns ([-\d.]+)',txt(p/'joint_global_freq.log')):
  jfr.append(dict(mhz=int(f),setup_ns=float(ss),hold_ns=float(hh),tns_ns=float(tt)))

 data['variants'][v]={'name':n,'global_setup_ns':float(gsl[-2]) if len(gsl)>=2 else None,'global_hold_ns':float(gsl[-1]) if len(gsl)>=2 else None,'joint_global_setup_ns':float(jsl[-2]) if len(jsl)>=2 else None,'joint_global_hold_ns':float(jsl[-1]) if len(jsl)>=2 else None,'joint_global_tns':jtns,'joint_global_area':getnum(r'Design area\s+([\d.]+)',txt(p/'joint_global.log')),'joint_global_freq_rows':jfr,'joint_global_best_mhz':max([x['mhz'] for x in jfr if min(x['setup_ns'],x['hold_ns'])>=0 and x['tns_ns']==0],default=None),'cycles':cycles,'cpi':cycles/1563 if cycles else None,'rtl_test':log.strip(),'program_test':(txt(p/'program_test.log') or txt(p/'program_tb.log')).strip(),'negative_test':(txt(p/'negative_test.log') or txt(p/'negative_tb.log')).strip(),
 'fpga_mapped_test':txt(p/'wrapper_mapped_test.log').strip(),'asic_mapped_program_test':txt(p/'tie_program_test.log').strip(),
 'asic':asic(v,'joint'),'fpga':{'paired':rows,'extra':tunes,'stress':stress,'median':statistics.median(mhzs) if mhzs else None,'best_paired':max(mhzs,default=None),'best_any':best,
 'throughput_mips_at_best':best*1563/cycles if best and cycles else None}}
data['baseline_no_repair']=asic('base','baseline')
P('summary.json').write_text(json.dumps(data,indent=2))
for v,x in data['variants'].items():
 print(v,'ASIC',x['asic'],'FPGA',x['fpga']['median'],x['fpga']['best_any'],'cycles',x['cycles'])
