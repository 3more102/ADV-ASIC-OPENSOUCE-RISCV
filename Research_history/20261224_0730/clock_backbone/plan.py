from pathlib import Path
import json,statistics,collections
# Source archived verified per-output D setup/hold sweep on the accepted base.
old=Path('<ARCHIVE_ROOT>/Research_history/20261224_0700/clock_output_clusters/cluster_plan.json')
rows=[r for q in json.loads(old.read_text()) for r in q['sinks']]
assert len(rows)==102
high=sorted((r for r in rows if r['setup']>55),key=lambda r:(r['x'],r['y']))
low=collections.defaultdict(list)
for r in rows:
 if r['setup']<=55:low[r['parent']].append(r)
def xy(rs):
 return round(statistics.median(r['x'] for r in rs)/54)*54,round(statistics.median(r['y'] for r in rs)/270)*270
def chunks(rs,maxsize):
 k=(len(rs)+maxsize-1)//maxsize
 size=(len(rs)+k-1)//k
 return [rs[i:i+size] for i in range(0,len(rs),size)]
backs=[];leaves=[]
for rs in chunks(high,20):
 x,y=xy(rs);n='out_backbone_'+str(len(backs));backs.append(dict(name=n,x=x,y=y,upstream='clknet_0_clk',sinks=len(rs)))
 for group in chunks(rs,8):
  x,y=xy(group);leaves.append(dict(name='out_recluster_'+str(len(leaves)),master='BUFx8_ASAP7_75t_SL' if len(group)>=5 else 'BUFx4_ASAP7_75t_SL',upstream=n+'_net',x=x,y=y,sinks=group,mode='one-stage-shorter-backbone'))
for parent,rs in sorted(low.items()):
 rs.sort(key=lambda r:(r['x'],r['y']))
 for group in chunks(rs,7):
  x,y=xy(group);leaves.append(dict(name='out_recluster_'+str(len(leaves)),master='BUFx8_ASAP7_75t_SL' if len(group)>=5 else 'BUFx4_ASAP7_75t_SL',parent=parent,x=x,y=y,sinks=group,mode='same-depth'))
assert sum(len(x['sinks']) for x in leaves)==102
Path('backbone_plan.json').write_text(json.dumps({'backbones':backs,'leaves':leaves},indent=2))
lines=[]
for b in backs:lines.append(f"create_clock_buffer {b['name']} BUFx24_ASAP7_75t_SL {b['upstream']} {b['x']} {b['y']}")
for l in leaves:
 src=l.get('upstream') or ('PARENT:'+l['parent'])
 lines.append(f"local_output_clock {l['name']} {l['master']} {src} {l['x']} {l['y']} "+'{'+' '.join(r['instance'] for r in l['sinks'])+'}')
Path('clusters.tcl').write_text('\n'.join(lines)+'\n')
print('Backbones',len(backs),'leaves',len(leaves),'shortened sinks',len(high),'same depth',len(rows)-len(high))
