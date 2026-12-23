#!/usr/bin/env python3
"""Reproducible candidate executor/ranker. Never calls an estimated route signoff."""
import argparse, concurrent.futures as cf, gzip, hashlib, json, os, pathlib, statistics, subprocess, sys, tempfile
ROOT=pathlib.Path(__file__).resolve().parent
TOOLS=ROOT.parent/'riscv-sequential-gate'
I=ROOT.parent/'rtl-work/icarus-dist/usr'
P=TOOLS/'fpga'; Y=P/'oss-cad-suite/bin/yosys'; N=P/'xc7/bin/nextpnr-xilinx'
os.chdir(ROOT)
from audit_fpga import audit
def sha(p):return hashlib.sha256(pathlib.Path(p).read_bytes()).hexdigest()
def run(cmd,cwd,log,timeout=600,required=True):
    with open(log,'w') as f:
        try:r=subprocess.run(list(map(str,cmd)),cwd=cwd,stdout=f,stderr=subprocess.STDOUT,timeout=timeout)
        except subprocess.TimeoutExpired:
            if required:raise
            return 124
    if required and r.returncode:raise RuntimeError(f"exit {r.returncode}: {log}")
    return r.returncode
def test(q,src,ref=None):
    out={}
    (q/'lazy_tb_long.v').write_text((ROOT/'lazy_tb.v').read_text().replace('repeat(5) @(negedge clk); if(!fault','repeat(12) @(negedge clk); if(!fault'))
    for tb in ['lazy_tb','program_tb','negative_tb']:
        run([I/'bin/iverilog','-B',I/'lib/x86_64-linux-gnu/ivl','-g2012','-s','tb','-Ptb.PIPE=2','-o',q/f'{tb}.vvp',src,q/'lazy_tb_long.v' if tb=='lazy_tb' else ROOT/f'{tb}.v'],ROOT,q/f'{tb}.compile.log')
        run([I/'bin/vvp',q/f'{tb}.vvp'],ROOT,q/f'{tb}.log')
        out[tb]=(q/f'{tb}.log').read_text()
    if ref:
        for filename,path,mod in [('gold.v',ref,'gold_core'),('new.v',src,'new_core')]:
            (q/filename).write_text(pathlib.Path(path).read_text().replace('module riscv_core','module '+mod,1))
        run([I/'bin/iverilog','-B',I/'lib/x86_64-linux-gnu/ivl','-g2012','-s','tb','-o',q/'miter.vvp',q/'gold.v',q/'new.v',ROOT/'ungated/miter/tb.v'],ROOT,q/'miter.compile.log')
        run([I/'bin/vvp',q/'miter.vvp'],ROOT,q/'miter.log');out['miter']=(q/'miter.log').read_text()
    if not all(v.startswith('PASS') for v in out.values()):raise RuntimeError('functional gate refused')
    return out
def route(q,seed,target=None,weight=10,critexp=2,spread=False):
    freq=target or 100;d=q/(f'strict{seed}_target{target}' if target else f'tune{seed}_w{weight}');d.mkdir(exist_ok=True)
    sdc=ROOT/'fpga.sdc'
    if target:sdc=d/'target.sdc';sdc.write_text(f'create_clock -name clk -period {1000/target} [get_ports clk]\n')
    cmd=[N,'--device','xc7z020clg400-1','--json',q/'wrapped.json','-o',f'xdc={ROOT}/fixed.xdc','--sdc',sdc,'--freq',freq,'--threads',2,'--seed',seed,'--placer-heap-timingweight',weight,'--placer-heap-critexp',critexp,'--report','report.json','--detailed-timing-report','--write','routed.json','-o','fasm=routed.fasm']
    if spread:cmd+=['--placer-heap-congestion-spread']
    if target is None:cmd+=['--timing-allow-fail']
    rc=run(cmd,d,d/'run.log',timeout=720,required=False)
    out={'seed':seed,'target':freq,'strict':target is not None,'weight':weight,'critexp':critexp,'spread':spread,'exit':rc}
    if (d/'report.json').exists():out['report']=json.loads((d/'report.json').read_text())
    if (d/'routed.fasm').exists():out['fasm_sha256']=sha(d/'routed.fasm')
    if rc==0:
        out['audit']=audit(d)
        if not out['audit']['timing_complete_internal']:raise RuntimeError('timing endpoint coverage failed')
    (d/'result.json').write_text(json.dumps(out,indent=2));return out
def fpga(args):
    src=pathlib.Path(args.source).resolve();ref=pathlib.Path(args.reference).resolve() if args.reference else None
    identity=hashlib.sha256((sha(src)+str(args.nowide)+str(args.seeds)+str(args.weight)+str(args.critexp)+str(args.spread)+sha(ROOT/'fixed.xdc')+sha(ROOT/'fpga.sdc')).encode()).hexdigest()
    ck=ROOT/f'experiment_{args.name}_{identity[:12]}.json'
    if ck.exists() or ck.with_suffix(".json.gz").exists():
        print(f'Cached exact candidate: {ck}');return
    q=pathlib.Path(tempfile.mkdtemp(prefix=f'extreme_{args.name}_'))
    tests=test(q,src,ref)
    flags='-nodsp'+(' -nowidelut' if args.nowide else '')
    run([Y,'-Q','-T','-p',f'read_verilog {src} {ROOT}/fpga_top.v; chparam -set PIPE 2 top; synth_xilinx -family xc7 -top top {flags}; check -assert; stat; write_json wrapped.json; write_verilog -noattr wrapped.v'],q,q/'synth.log')
    (q/'fpga_tb_long.v').write_text((ROOT/'fpga_tb.v').read_text().replace('repeat(8) @(negedge clk);','repeat(16) @(negedge clk);'))
    run([I/'bin/iverilog','-B',I/'lib/x86_64-linux-gnu/ivl','-g2012','-DMAPPED','-s','tb','-o',q/'wrapper.vvp',q/'wrapped.v',P/'oss-cad-suite/share/yosys/xilinx/cells_sim.v',q/'fpga_tb_long.v'],ROOT,q/'wrapper.compile.log')
    run([I/'bin/vvp',q/'wrapper.vvp'],ROOT,q/'wrapper.log');tests['mapped']=(q/'wrapper.log').read_text()
    assert tests['mapped'].startswith('PASS')
    with cf.ThreadPoolExecutor(max_workers=min(args.jobs,3)) as ex:results=list(ex.map(lambda s:route(q,s,weight=args.weight,critexp=args.critexp,spread=args.spread),args.seeds))
    good=[r for r in results if r.get('audit',{}).get('timing_complete_internal')]
    if not good:raise RuntimeError('no covered routed results')
    top=max(good,key=lambda r:r['audit']['mhz']);peak=top['audit']['mhz'];target=int(peak)
    # Record strict floor and boundary on same seed. No target is credited if native exit or coverage fails.
    strict=[route(q,top['seed'],target,args.weight,args.critexp,args.spread),route(q,top['seed'],target+1,args.weight,args.critexp,args.spread)] if args.strict else []
    obj={'name':args.name,'identity':identity,'source_sha256':sha(src),'source':src.read_text(),'nowide':args.nowide,'weight':args.weight,'critexp':args.critexp,'spread':args.spread,'tests':tests,'results':results,'strict':strict,'best_mhz':peak,'median_mhz':statistics.median(r['audit']['mhz'] for r in good),'tmp':str(q),'scope':'XC7 internal setup only; board I/O and hold not established'}
    ck=ck.with_suffix('.json.gz');t=ck.with_suffix('.tmp');
    with gzip.open(t,'wt',compresslevel=6) as f:json.dump(obj,f,indent=2)
    assert json.loads(gzip.open(t,'rt').read())['identity']==identity
    t.replace(ck);print(ck,peak,obj['median_mhz'])
def pareto(xs,keys):
    return [x for x in xs if not any(y is not x and all(y[k]>=x[k] for k in keys) and any(y[k]>x[k] for k in keys) for y in xs)]
def rank(args):
    # Existing verified artifacts: keep clocks and throughput separate; no fabricated power.
    f=json.loads((ROOT/'summary.json').read_text())['variants']
    rows=[]
    for k,v in f.items():
        fp=v['fpga'];best=max(fp.get('paired',[])+fp.get('extra',[]),key=lambda r:r['mhz'])
        if not best['timing_complete_internal']:continue
        rows.append({'name':k,'mhz':best['mhz'],'mips':fp['throughput_mips_at_best'],'median':fp['median'],'neg_lut':-best['utilization']['SLICE_LUTX'],'neg_ff':-best['utilization']['SLICE_FFX']})
    for k,n in [('splitmem',6313),('ungated',5907),('shiftpipe',6012),('unified_shift',5907),('unified_nowide',5907),('lean_write',4750),('lean_unified',4750),('lean_write_nowide',4750),('shiftfront',5907)]:
        r=[json.loads(p.read_text()) for p in sorted((ROOT/k).glob('tune*/audit.json'))];r=[v for v in r if v['timing_complete_internal']]
        if not r:continue
        b=max(r,key=lambda z:z['mhz'])
        rows.append({'name':k,'mhz':b['mhz'],'mips':b['mhz']*1563/n,'median':statistics.median(z['mhz'] for z in r),'neg_lut':-b['utilization']['SLICE_LUTX'],'neg_ff':-b['utilization']['SLICE_FFX']})
    for file in sorted(list(ROOT.glob('experiment_*.json'))+list(ROOT.glob('experiment_*.json.gz'))):
        d=json.loads(gzip.open(file,'rt').read() if file.suffix=='.gz' else file.read_text()); rr=[r['audit'] for r in d['results'] if r.get('audit',{}).get('timing_complete_internal')];b=max(rr,key=lambda z:z['mhz']);import re
        n=int(re.search(r'total_cycles=(\d+)',d['tests']['lazy_tb'])[1])
        rows.append({'name':d['name'],'mhz':b['mhz'],'mips':b['mhz']*1563/n,'median':statistics.median(z['mhz'] for z in rr),'neg_lut':-b['utilization']['SLICE_LUTX'],'neg_ff':-b['utilization']['SLICE_FFX']})
    asic=[]
    for p in ROOT.glob('splitmem/**/accepted_fine.json'):
        x=json.loads(p.read_text())
        if not (x['accepted'] and x['drc']==0 and x['electrical']==0 and min(x['setup'],x['hold'])>=0 and x['unloaded_proven'] and x['func'].startswith('PASS')):continue
        asic.append({'name':str(p.relative_to(ROOT)),'mhz':x['peak'],'mips':x['peak']*1563/6313,'neg_area':-x['area'],'setup':x['setup'],'hold':x['hold']})
    out={'fpga_scope':'internally routed setup, not board signoff','fpga':sorted(rows,key=lambda x:x['mhz'],reverse=True),'fpga_pareto':pareto(rows,['mhz','mips','median','neg_lut','neg_ff']),'asic_scope':'extracted Nangate45 typical only','asic_pareto':pareto(asic,['mhz','mips','neg_area']),'power':'not measured; no fabricated estimates'}
    f=ROOT/'extreme_rank.json';f.write_text(json.dumps(out,indent=2));print(f,'FPGA best',max(rows,key=lambda x:x['mhz']),'ASIC best',max(asic,key=lambda x:x['mhz']))
if __name__=='__main__':
    ap=argparse.ArgumentParser();sub=ap.add_subparsers(dest='kind',required=True);f=sub.add_parser('fpga');f.add_argument('name');f.add_argument('source');f.add_argument('--reference');f.add_argument('--nowide',action='store_true');f.add_argument('--seeds',nargs='+',type=int,default=[1,2,3]);f.add_argument('--jobs',type=int,default=2);f.add_argument('--weight',type=int,default=10);f.add_argument('--critexp',type=int,default=2);f.add_argument('--spread',action='store_true');f.add_argument('--strict',action='store_true');sub.add_parser('rank')
    a=ap.parse_args();(fpga if a.kind=='fpga' else rank)(a)
