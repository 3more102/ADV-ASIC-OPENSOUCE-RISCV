from pathlib import Path
import json,csv,glob,collections,re,math,hashlib
def audit(path):
 p=Path(path);d=json.load((p/'report.json').open());m=next(iter(json.load((p/'routed.json').open())['modules'].values()));cells=m['cells']
 def bits(c,k):return {x for x in c['connections'].get(k,[]) if isinstance(x,int)}
 def bydir(c,d):return set().union(*(bits(c,k) for k,v in c['port_directions'].items() if v==d))
 pads={n:c for n,c in cells.items() if c['type']=='PAD'}
 pinmap={n.strip():p for p,n in re.findall(r'PACKAGE_PIN (\S+) IOSTANDARD LVCMOS33 \} \[get_ports \{ (.*?) \}\]',(Path(__file__).resolve().parents[1]/'Constraints/fixed.xdc').read_text())}
 sites={x['pin']:x['site'] for x in csv.DictReader(open(Path(__file__).resolve().parents[1]/'Technology/Xilinx/package_pins.csv'))}
 assert set(pads)==set(pinmap)
 for n,c in pads.items():
  a=c['attributes'];assert a['PACKAGE_PIN']==pinmap[n] and a['IOSTANDARD']=='LVCMOS33' and a['NEXTPNR_BEL'].split('/')[0]==sites[pinmap[n]]
 assert list(d['fmax'])==['clk']; v=d['fmax']['clk']; target=float(re.search(r'-period\s+([0-9.]+)',(p/'target.sdc').read_text())[1]); actual=1000.0/v['constraint']; assert 0<=target-actual<=0.0021, (target,actual); assert v['achieved']>=v['constraint']; assert "device 'xc7z020clg400-3'" in (p/'run.log').read_text()
 top=set(m['ports']['clk']['bits']); ib=[c for c in cells.values() if c['type']=='IOB33_INBUF_EN' and bits(c,'PAD')==top];assert len(ib)==1
 gb=[c for c in cells.values() if c['type']=='BUFGCTRL' and bits(c,'I0')==bits(ib[0],'OUT')];assert len(gb)==1
 gclk=bits(gb[0],'O')
 ff={n:c for n,c in cells.items() if c['type']=='SLICE_FFX'}
 ram={n:c for n,c in cells.items() if c['attributes'].get('X_LUT_AS_DRAM','').strip()=='1'}
 assert all(bits(c,'CK')==gclk for c in ff.values())
 assert all(bits(c,'CLK')==gclk for c in ram.values())
 assert not [n for n,c in cells.items() if c['type'].startswith(('DSP48','RAMB','FIFO'))]
 # Build combinational reachability from clocked FF Q; LUTRAM only async read-address arcs (not write-to-read).
 reached=set().union(*(bits(c,'Q') for c in ff.values()))
 def inp(n,c):
  if n in ram:
   return set().union(*(bits(c,k) for k,a in c['attributes'].items() if k.startswith('X_ORIG_PORT_') and a.startswith('RADR') for k in [k.removeprefix('X_ORIG_PORT_')]))
  if c['type']=='SLICE_LUTX':
   q=[k.removeprefix('X_ORIG_PORT_') for k,v in c['attributes'].items() if k.startswith('X_ORIG_PORT_') and v.startswith('I') and c['port_directions'].get(k.removeprefix('X_ORIG_PORT_'))=='input']
   if q:return set().union(*(bits(c,k) for k in q))
  return bydir(c,'input')
 comb={n:c for n,c in cells.items() if c['type'] in ('SLICE_LUTX','CARRY4','SELMUX2_1')}
 adj=collections.defaultdict(set)
 for n,c in comb.items():
  outs=bydir(c,'output')
  for i in inp(n,c):adj[i]|=outs
 todo=list(reached)
 while todo:
  for o in adj[todo.pop()]:
   if o not in reached: reached.add(o);todo.append(o)
 expected_ff={(n,k) for n,c in ff.items() for k in ('D','CE','SR') if bits(c,k)&reached}
 expected_ram={(n,k) for n,c in ram.items() for k in c['connections'] if (k.startswith(('DI','WA')) or k=='WE') and bits(c,k)&reached}
 records=d['detailed_net_timings']
 obs={(e['cell'],e['port']) for x in records for e in x['endpoints'] if e['event']=='posedge clk'}
 observed_ff={x for x in obs if x[0] in ff}; observed_ram={x for x in obs if x[0] in ram}
 crit=d['critical_paths'];assert crit and all(x['from']=='posedge clk' and x['to']=='posedge clk' for x in crit)
 assert 'Program finished normally.' in (p/'run.log').read_text()
 out=dict(mhz=v['achieved'],constraint=v['constraint'],requested_period_ns=target,native_constraint_period_ns=actual,device='xc7z020clg400-3',scope='separate scaled speed-grade timing model; not board or architectural improvement',ff=len(ff),ram_lut_cells=len(ram),pads=len(pads),ff_expected=len(expected_ff),ff_observed=len(observed_ff),ff_missing=sorted(expected_ff-observed_ff),ff_extra=sorted(observed_ff-expected_ff),ram_expected=len(expected_ram),ram_observed=len(observed_ram),ram_missing=sorted(expected_ram-observed_ram),ram_extra=sorted(observed_ram-expected_ram),
 utilization={k:x['used'] for k,x in d['utilization'].items() if x['used']})
 out['timing_complete_internal']=not out['ff_missing'] and not out['ram_missing']
 (p/'audit.json').write_text(json.dumps(out,indent=2))
 return out
if __name__=='__main__':
 for f in sorted(glob.glob('*/sweep*/routed.json')):
  p=Path(f).parent
  try:
   r=audit(p);print(p,round(r['mhz'],3),'ff',r['ff_expected'],r['ff_observed'],'ram',r['ram_expected'],r['ram_observed'],'missing',len(r['ff_missing']),len(r['ram_missing']),'extra',len(r['ff_extra']),len(r['ram_extra']))
  except Exception as e: print(p,'REFUSED',repr(e))
