from pathlib import Path
import json,re,hashlib,sys
p=Path(sys.argv[1])
r=json.loads((p/'report.json').read_text());path=r['critical_paths'][0]['path'];s=(p/'routed.sdf').read_text()
assert re.search(r'\(TIMESCALE\s+1ps\)',s),s[:500]
arcs={}
for a,b,x,y in re.findall(r'\(INTERCONNECT\s+(\S+)\s+(\S+)\s+\((\d+:\d+:\d+)\)\s+\((\d+:\d+:\d+)\)\)',s):
 a,b=a.replace('\\',''),b.replace('\\','')
 arcs.setdefault((a,b),[]).append((x,y))
details=[]
for step in path:
 if step['type']!='routing':continue
 a,b=(step[k]['cell']+'/'+step[k]['port'] for k in ('from','to'))
 ps=round(step['delay']*1000);assert arcs[(a,b)]==[(f'{ps}:{ps}:{ps}',f'{ps}:{ps}:{ps}')],(step,arcs.get((a,b)))
 details.append({'from':a,'to':b,'report_ps':ps,'native_sdf_ps':ps})
total=sum(round(x['delay']*1000) for x in path)
v=r['fmax']['clk'];assert abs(1e6/total-v['achieved'])<.0001
out={'scope':'exact routed SDF interconnect arcs and reported logic/check delay sum, not timing-annotated simulation',
     'routing_arcs':details,'report_total_ps':total,'logic_ps':total-sum(x['report_ps'] for x in details),
     'routing_ps':sum(x['report_ps'] for x in details),'computed_MHz':1e6/total,'native_MHz':v['achieved'],
     'sdf_sha256':hashlib.sha256((p/'routed.sdf').read_bytes()).hexdigest()}
print(json.dumps(out,indent=2));(p/'critical_sdf_crosscheck.json').write_text(json.dumps(out,indent=2,sort_keys=True)+'\n')
